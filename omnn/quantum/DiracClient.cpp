#include "DiracClient.h"
#include <boost/beast/core.hpp>
#include <boost/beast/http.hpp>
#include <boost/beast/version.hpp>
#include <boost/beast/ssl.hpp>
#include <boost/json.hpp>
#include <boost/asio/connect.hpp>
#include <boost/asio/ip/tcp.hpp>
#include <boost/asio/ssl.hpp>
#ifdef _WIN32
#include <windows.h>
#include <wincrypt.h>
#include <openssl/x509.h>
#include <openssl/ssl.h>
#endif
#include <iostream>
#include <cstdlib>
#include <stdexcept>

namespace beast = boost::beast;
namespace http = beast::http;
namespace net = boost::asio;
namespace ssl = net::ssl;
using tcp = net::ip::tcp;

namespace omnn {
namespace quantum {

#ifdef _WIN32
// vcpkg's OpenSSL on Windows does not read the Windows certificate store,
// so set_default_verify_paths() leaves the trust store empty. Load the
// system root certificates explicitly.
static void loadWindowsRootCertificates(ssl::context& ctx) {
    HCERTSTORE hStore = CertOpenSystemStoreW(0, L"ROOT");
    if (!hStore) return;
    X509_STORE* store = SSL_CTX_get_cert_store(ctx.native_handle());
    PCCERT_CONTEXT cert = nullptr;
    while ((cert = CertEnumCertificatesInStore(hStore, cert)) != nullptr) {
        const unsigned char* der = cert->pbCertEncoded;
        if (X509* x509 = d2i_X509(nullptr, &der, static_cast<long>(cert->cbCertEncoded))) {
            X509_STORE_add_cert(store, x509);  // duplicates are harmless
            X509_free(x509);
        }
    }
    CertCloseStore(hStore, 0);
}
#endif

static std::string envOr(const char* name, const std::string& fallback = "") {
    const char* value = std::getenv(name);
    if (!value) return fallback;
    return value;
}

DiracClient::DiracClient(const std::string& token, const std::string& apiUrl) {
    if (!token.empty()) {
        _refreshToken = token;
    } else if (!envOr("QCI_TOKEN").empty()) {
        _refreshToken = envOr("QCI_TOKEN");
    } else if (!envOr("QCI_PASSWORD").empty()) {
        _refreshToken = envOr("QCI_PASSWORD");
    } else if (!envOr("QCI_LOGIN").empty()) {
        _refreshToken = envOr("QCI_LOGIN");
    } else {
        throw std::runtime_error("QCI_TOKEN (or QCI_LOGIN/QCI_PASSWORD) environment variable must be set");
    }

    if (!apiUrl.empty()) {
        _apiUrl = apiUrl;
    } else if (!envOr("QCI_API_URL").empty()) {
        _apiUrl = envOr("QCI_API_URL");
    } else {
        _apiUrl = "https://api.qci-prod.com";
    }
}

std::string DiracClient::extractJsonValue(const std::string& json, const std::string& key) {
    std::string needle = "\"" + key + "\"";
    size_t pos = json.find(needle);
    if (pos == std::string::npos) return "";
    pos = json.find(':', pos);
    if (pos == std::string::npos) return "";
    size_t valueStart = json.find_first_not_of(" \t\r\n", pos + 1);
    if (valueStart == std::string::npos) return "";
    if (json[valueStart] == '"') {
        size_t end = json.find('"', valueStart + 1);
        if (end == std::string::npos) return "";
        return json.substr(valueStart + 1, end - valueStart - 1);
    }
    size_t end = json.find_first_of(",}]", valueStart);
    if (end == std::string::npos) end = json.size();
    return json.substr(valueStart, end - valueStart);
}

std::string DiracClient::getAccessToken() {
    if (!_accessToken.empty()) return _accessToken;

    try {
        std::string body = Send(DiracRestAPI::CreateAccessToken(),
            boost::json::serialize(DiracRestAPI::AccessTokenBody(_refreshToken)));
        _accessToken = extractJsonValue(body, "access_token");
    } catch (...) {
        _accessToken.clear();
    }
    if (_accessToken.empty()) {
        // Accept a caller-provided access token directly.
        _accessToken = _refreshToken;
    }
    return _accessToken;
}

std::string DiracClient::Send(const DiracRestAPI::Request& request,
                             const std::string& payload) {
    // Parse URL (assuming https://host/path)
    std::string host;
    const auto& endpoint = request.target;
    std::string path = endpoint;

    std::string url = _apiUrl;
    size_t protocol_pos = url.find("://");
    if (protocol_pos != std::string::npos) {
        url = url.substr(protocol_pos + 3);
    }

    size_t host_end = url.find("/");
    std::string basePath;
    if (host_end == std::string::npos) {
        host = url;
    } else {
        host = url.substr(0, host_end);
        // If _apiUrl has a path, prepend it to endpoint
        basePath = url.substr(host_end);
    }
    if (basePath.size() > 1 && basePath.back() == '/') basePath.pop_back();
    if (!basePath.empty()) path = basePath + (endpoint.empty() || endpoint.front() == '/' ? endpoint : "/" + endpoint);

    // Networking setup
    net::io_context ioc;
    ssl::context ctx(ssl::context::tlsv12_client);
    ctx.set_default_verify_paths();
#ifdef _WIN32
    loadWindowsRootCertificates(ctx);
#endif

    tcp::resolver resolver(ioc);
    beast::ssl_stream<beast::tcp_stream> stream(ioc, ctx);
    stream.set_verify_mode(ssl::verify_peer);
    stream.set_verify_callback(ssl::host_name_verification(host));

    if (!SSL_set_tlsext_host_name(stream.native_handle(), host.c_str())) {
        throw std::runtime_error("Failed to set SNI hostname");
    }

    auto const results = resolver.resolve(host, "443");
    beast::get_lowest_layer(stream).connect(results);
    stream.handshake(ssl::stream_base::client);

    // Request setup
    http::request<http::string_body> req;
    req.version(11);
    req.method(request.method);

    req.target(path);
    req.set(http::field::host, host);
    req.set(http::field::user_agent, BOOST_BEAST_VERSION_STRING);
    if (request.authenticated) {
        req.set(http::field::authorization, "Bearer " + getAccessToken());
    }
    req.set(http::field::content_type, "application/json");

    if (!payload.empty()) {
        req.body() = payload;
        req.prepare_payload();
    }

    http::write(stream, req);

    // Response setup
    beast::flat_buffer buffer;
    http::response<http::string_body> res;
    http::read(stream, buffer, res);

    // Graceful shutdown
    beast::error_code ec;
    stream.shutdown(ec);

    if (res.result() < http::status::ok || res.result() >= http::status::multiple_choices) {
        throw std::runtime_error("API request failed with status " + std::to_string(static_cast<int>(res.result())) + ": " + res.body());
    }

    return res.body();
}

std::string DiracClient::UploadProblem(const std::string& jsonProblem) {
    namespace json = boost::json;
    json::value parsed = json::parse(jsonProblem);
    const json::object& root = parsed.as_object();

    std::string fileName = "file.json";
    if (root.contains("file_name") && root.at("file_name").is_string()) {
        fileName = std::string(root.at("file_name").as_string());
    }

    const json::object& fileConfig = root.at("file_config").as_object();
    if (fileConfig.empty()) throw std::runtime_error("file_config must contain exactly one file type");
    auto it = fileConfig.begin();
    std::string fileType = std::string(it->key());
    const json::object& typeConfig = it->value().as_object();

    int64_t numVars = 0;
    if (typeConfig.contains("num_variables") && typeConfig.at("num_variables").is_int64()) {
        numVars = typeConfig.at("num_variables").as_int64();
    } else if (typeConfig.contains("num_variables") && typeConfig.at("num_variables").is_uint64()) {
        numVars = static_cast<int64_t>(typeConfig.at("num_variables").as_uint64());
    } else if (typeConfig.contains("num_variables") && typeConfig.at("num_variables").is_double()) {
        numVars = static_cast<int64_t>(typeConfig.at("num_variables").as_double());
    } else {
        throw std::runtime_error("file_config.<type>.num_variables is required");
    }

    json::object metaTypeConfig;
    for (const auto& field : typeConfig) {
        if (field.key() != "data")
            metaTypeConfig.emplace(field.key(), field.value());
    }
    metaTypeConfig["num_variables"] = numVars;
    json::object metaFileConfig;
    metaFileConfig[fileType] = metaTypeConfig;
    json::object metadata;
    metadata["file_name"] = fileName;
    metadata["file_config"] = metaFileConfig;

    std::string uploadResponse = Send(DiracRestAPI::HostNewJSON(), json::serialize(metadata));
    std::string fileId = extractJsonValue(uploadResponse, "file_id");
    if (fileId.empty()) throw std::runtime_error("file upload response missing file_id: " + uploadResponse);

    json::object patchTypeConfig;
    if (typeConfig.contains("data")) patchTypeConfig["data"] = typeConfig.at("data");
    json::object patchFileConfig;
    patchFileConfig[fileType] = patchTypeConfig;
    json::object patch;
    patch["file_config"] = patchFileConfig;

    Send(DiracRestAPI::UpdateFileContents(fileId), json::serialize(patch));
return"{\"file_id\":\""+fileId+"\"}";
}

std::string DiracClient::CreateJob(const std::string& problemId, const std::string& device) {
    std::string payload = "{\"job_submission\":{\"problem_config\":{\"normalized_qudit_hamiltonian_optimization_continuous\":{\"hamiltonian_file_id\":\"" + problemId + "\"}},\"device_config\":{\"" + device + "\":{}}}}";
return Send(DiracRestAPI::CreateJob(), payload);
}

std::string DiracClient::CreateJob(const boost::json::object& jobBody) {
    return Send(DiracRestAPI::CreateJob(), boost::json::serialize(jobBody));
}

std::string DiracClient::PollJobStatus(const std::string& jobId) {
    std::string body = Send(DiracRestAPI::GetJobStatus(jobId));
    std::string status = extractJsonValue(body, "status");
    if (!status.empty()) return status;
    return body;
}

std::string DiracClient::GetJobResult(const std::string& jobId) {
    std::string info = Send(DiracRestAPI::GetJob(jobId));
    boost::system::error_code parseError;
    const auto parsed = boost::json::parse(info, parseError);
    if (parsed.is_object()) {
        const auto* result = parsed.as_object().if_contains("job_result");
        if (result && result->is_object()) {
            if (const auto* id = result->as_object().if_contains("file_id"); id && id->is_string())
                return boost::json::serialize(DownloadFile(std::string(id->as_string())));
        }
    }
    std::string fileId = extractJsonValue(info, "file_id");
    if (!fileId.empty()) {
        return Send(DiracRestAPI::GetFileContents(fileId));
    }
    return info;
}

boost::json::object DiracClient::DownloadFile(const std::string& fileId) {
    namespace json = boost::json;
    auto file = json::parse(Send(DiracRestAPI::GetFile(fileId))).as_object();
    const auto parts = file.at("num_parts").to_number<std::uint64_t>();
    auto& config = file.at("file_config").as_object();
    for (std::uint64_t part = 0; part < parts; ++part) {
        const auto chunk = json::parse(Send(DiracRestAPI::GetFileContents(fileId, part + 1)));
        for (const auto& type : chunk.as_object().at("file_config").as_object()) {
            auto& target = config.emplace(type.key(), json::object{}).first->value().as_object();
            for (const auto& field : type.value().as_object()) {
                auto& array = target.emplace(field.key(), json::array{}).first->value().as_array();
                const auto& values = field.value().as_array();
                array.insert(array.end(), values.begin(), values.end());
            }
        }
    }
    return file;
}

} // namespace quantum
} // namespace omnn
