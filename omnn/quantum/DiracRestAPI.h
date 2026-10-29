#pragma once

#include <cstdint>
#include <optional>
#include <stdexcept>
#include <string>
#include <vector>
#include <boost/beast/http/verb.hpp>
#include <boost/json.hpp>

namespace omnn {
namespace quantum {

// QCI cloud optimization requests and payloads.
struct DiracRestAPI {
    using Method = boost::beast::http::verb;

    struct Request {
        Method method;
        std::string target;
        bool authenticated = true;
    };

    struct JobOptions {
        std::uint64_t numSamples = 1;
        std::optional<std::string> name;
        std::optional<std::vector<std::string>> tags;
    };

    struct Dirac3Options {
        JobOptions job;
        std::optional<boost::json::value> meanPhotonNumber;
        std::optional<unsigned> quantumFluctuationCoefficient;
        bool dirac3s = false;
    };

    // QUBO takes a square matrix and encodes zero-based coordinate entries.
    static boost::json::object QuboFile(const std::string& name, const boost::json::array& matrix) {
        const auto size = matrix.size();
        boost::json::array entries;
        for (std::size_t i = 0; i < size; ++i) {
            const auto& row = matrix[i].as_array();
            if (row.size() != size)
                throw std::invalid_argument("QUBO matrix must be square");
            for (std::size_t j = 0; j < size; ++j) {
                const auto& coefficient = row[j];
                if (!coefficient.is_number())
                    throw std::invalid_argument("QUBO coefficients must be numeric");
                entries.emplace_back(boost::json::object{{"i", i}, {"j", j}, {"val", coefficient}});
            }
        }
        return File(name, "qubo", {{"num_variables", size}, {"data", entries}});
    }

    // Polynomial terms use one-based variable indices and zero padding.
    static boost::json::object PolynomialFile(const std::string& name, std::uint64_t numVariables,
                                              unsigned minDegree, unsigned maxDegree,
                                              const boost::json::array& terms) {
        return File(name, "polynomial", {{"num_variables", numVariables},
                    {"min_degree", minDegree}, {"max_degree", maxDegree}, {"data", terms}});
    }

    static boost::json::object File(const std::string& name, const std::string& type,
                                    const boost::json::object& config) {
        return {{"file_name", name}, {"file_config", boost::json::object{{type, config}}}};
    }

    static boost::json::object FilePart(const std::string& type, const boost::json::object& config) {
        return {{"file_config", boost::json::object{{type, config}}}};
    }

    static boost::json::object QuboJob(const std::string& fileId, const JobOptions& options) {
        return job("quadratic_unconstrained_binary_optimization", {{"qubo_file_id", fileId}},
                   "dirac-1", {}, options);
    }

    static boost::json::object GraphPartitionJob(const std::string& fileId, const JobOptions& options,
                                                 std::optional<unsigned> partitions = {},
                                                 const std::optional<boost::json::value>& alpha = {},
                                                 const std::optional<boost::json::value>& gamma = {}) {
        boost::json::object problem{{"graph_file_id", fileId}};
        if (partitions)
            problem["num_paritions"] = *partitions; // Spelling used by qci-client 5.0.3.
        if (alpha)
            problem["alpha"] = *alpha;
        if (gamma)
            problem["gamma"] = *gamma;
        return job("graph_partitioning", problem, "dirac-1", {}, options);
    }

    static boost::json::object ConstrainedBinaryJob(const std::string& constraintsFileId,
                                                    const std::optional<std::string>& objectiveFileId,
                                                    const JobOptions& options,
                                                    const std::optional<boost::json::value>& alpha = {},
                                                    const std::optional<boost::json::value>& atol = {}) {
        boost::json::object problem{{"constraints_file_id", constraintsFileId},
                                    {"objective_file_id", boost::json::value_from(objectiveFileId)}};
        if (alpha)
            problem["alpha"] = *alpha;
        if (atol)
            problem["atol"] = *atol;
        return job("quadratic_linearly_constrained_binary_optimization", problem, "dirac-1", {}, options);
    }

    static boost::json::object IsingJob(const std::string& polynomialFileId, const JobOptions& options) {
        return job("ising_hamiltonian_optimization", {{"polynomial_file_id", polynomialFileId}},
                   "dirac-1", {}, options);
    }

    static boost::json::object ContinuousJob(const std::string& fileId,
                                             const boost::json::value& sumConstraint,
                                             unsigned relaxationSchedule, const Dirac3Options& options) {
        if (relaxationSchedule < 1 || relaxationSchedule > 4)
            throw std::invalid_argument("Continuous Dirac-3 relaxation schedule must be in [1, 4]");
        auto config = dirac3Config(options);
        config["sum_constraint"] = sumConstraint;
        config["relaxation_schedule"] = relaxationSchedule;
        return job("normalized_qudit_hamiltonian_optimization", {{"polynomial_file_id", fileId}},
                   options.dirac3s ? "dirac-3s" : "dirac-3_normalized_qudit", config, options.job);
    }

    // Each level count is the corresponding variable's upper bound plus one.
    static boost::json::object IntegerJob(const std::string& fileId,
                                          const std::vector<std::uint64_t>& numLevels,
                                          std::optional<unsigned> relaxationSchedule,
                                          const Dirac3Options& options) {
        auto config = dirac3Config(options);
        config["num_levels"] = boost::json::value_from(numLevels);
        if (relaxationSchedule)
            config["relaxation_schedule"] = *relaxationSchedule;
        return job("qudit_hamiltonian_optimization", {{"polynomial_file_id", fileId}},
                   options.dirac3s ? "dirac-3s" : "dirac-3_qudit", config, options.job);
    }

    static Request CreateAccessToken() {
        return {Method::post, "/auth/v1/access-tokens/", false};
    }

    static boost::json::object AccessTokenBody(const std::string& refreshToken) {
        return {{"refresh_token", refreshToken}};
    }

    static Request HostNewJSON() {
        return {Method::post, Files};
    }

    static Request ListFiles() {
        return {Method::get, Files};
    }

    static Request GetFile(const std::string& fileId) {
        return {Method::get, Files + ('/' + fileId)};
    }

    static Request UpdateFileContents(const std::string& fileId, std::uint64_t part = 1) {
        return {Method::patch, fileContents(fileId, part)};
    }

    static Request GetFileContents(const std::string& fileId, std::uint64_t part = 1) {
        return {Method::get, fileContents(fileId, part)};
    }

    static Request CreateJob() {
        return {Method::post, Jobs};
    }

    static Request GetJob(const std::string& jobId) {
        return {Method::get, Jobs + ('/' + jobId)};
    }

    static Request GetJobStatus(const std::string& jobId) {
        return {Method::get, Jobs + ('/' + jobId) + "/status"};
    }

    enum class MetricsVersion { Legacy, V1, V2 };

    static Request GetJobMetrics(const std::string& jobId, MetricsVersion version = MetricsVersion::V2) {
        auto request = GetJob(jobId);
        request.target += "/metrics";
        if (version == MetricsVersion::V2)
            request.target += "/v2";
        else if (version == MetricsVersion::V1)
            request.target += "/v1";
        return request;
    }

    static Request GetAllocations() {
        return {Method::get, std::string(Jobs) + "/allocations"};
    }

    static Request CancelJob(const std::string& jobId) {
        return {Method::patch, GetJob(jobId).target};
    }

    static boost::json::object CancelJobBody(const std::string& utcTimestamp) {
        return {{"job_status", boost::json::object{{"cancelled_at_rfc3339nano", utcTimestamp}}}};
    }

private:
    static constexpr char Files[] = "/optimization/v1/files";
    static constexpr char Jobs[] = "/optimization/v1/jobs";

    static std::string fileContents(const std::string& fileId, std::uint64_t part) {
        if (part == 0)
            throw std::invalid_argument("File part numbers start at 1");
        return GetFile(fileId).target + "/contents/" + std::to_string(part);
    }

    static boost::json::object dirac3Config(const Dirac3Options& options) {
        boost::json::object config;
        if (options.meanPhotonNumber)
            config["mean_photon_number"] = *options.meanPhotonNumber;
        if (options.quantumFluctuationCoefficient)
            config["quantum_fluctuation_coefficient"] = *options.quantumFluctuationCoefficient;
        return config;
    }

    static boost::json::object job(const char* problemType, const boost::json::object& problemConfig,
                                   const char* device, boost::json::object deviceConfig,
                                   const JobOptions& options) {
        deviceConfig["num_samples"] = options.numSamples;
        boost::json::object submission{
            {"problem_config", boost::json::object{{problemType, problemConfig}}},
            {"device_config", boost::json::object{{device, deviceConfig}}}
        };
        if (options.name)
            submission["job_name"] = *options.name;
        if (options.tags)
            submission["job_tags"] = boost::json::value_from(*options.tags);
        return {{"job_submission", submission}};
    }
};

} // namespace quantum
} // namespace omnn
