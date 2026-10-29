#define BOOST_TEST_MODULE DiracRestAPI test
#include <omnn/quantum/DiracRestAPI.h>

#include <boost/test/unit_test.hpp>

namespace {
using API = omnn::quantum::DiracRestAPI;
using Method = API::Method;
namespace json = boost::json;

void checkRequest(const API::Request& request, Method method, const char* target, bool authenticated = true) {
    BOOST_TEST_CONTEXT(target) {
        BOOST_CHECK(request.method == method);
        BOOST_TEST(request.target == target);
        BOOST_TEST(request.authenticated == authenticated);
    }
}

void checkBody(const json::object& body, const char* expected) {
    BOOST_CHECK_EQUAL(body, json::parse(expected).as_object());
}

void checkDirac1Job(const json::object& body, const char* type, const char* config) {
    const json::object expected{
        {"job_submission", json::object{
            {"problem_config", json::object{{type, json::parse(config)}}},
            {"device_config", json::object{{"dirac-1", json::object{{"num_samples", 1}}}}}
        }}
    };
    BOOST_CHECK_EQUAL(body, expected);
}
}

BOOST_AUTO_TEST_CASE(token_exchange_omits_bearer_authentication) {
    checkRequest(API::CreateAccessToken(), Method::post, "/auth/v1/access-tokens/", false);
    checkBody(API::AccessTokenBody("token\"with\\escapes"), R"({"refresh_token":"token\"with\\escapes"})");
}

BOOST_AUTO_TEST_CASE(file_routes_support_metadata_and_numbered_parts) {
    checkRequest(API::HostNewJSON(), Method::post, "/optimization/v1/files");
    checkRequest(API::ListFiles(), Method::get, "/optimization/v1/files");
    checkRequest(API::GetFile("file-1"), Method::get, "/optimization/v1/files/file-1");
    checkRequest(API::UpdateFileContents("file-1"), Method::patch, "/optimization/v1/files/file-1/contents/1");
    checkRequest(API::UpdateFileContents("file-1", 2), Method::patch, "/optimization/v1/files/file-1/contents/2");
    checkRequest(API::GetFileContents("file-1"), Method::get, "/optimization/v1/files/file-1/contents/1");
    checkRequest(API::GetFileContents("file-1", 3), Method::get, "/optimization/v1/files/file-1/contents/3");
    BOOST_CHECK_THROW(API::UpdateFileContents("file-1", 0), std::invalid_argument);
    BOOST_CHECK_THROW(API::GetFileContents("file-1", 0), std::invalid_argument);
}

BOOST_AUTO_TEST_CASE(file_payloads_preserve_data_and_metadata) {
    const auto matrix = json::parse("[[-1,0],[1.5,18446744073709551615]]").as_array();
    checkBody(API::QuboFile("qubo", matrix),
        R"({"file_name":"qubo","file_config":{"qubo":{"num_variables":2,"data":[{"i":0,"j":0,"val":-1},{"i":0,"j":1,"val":0},{"i":1,"j":0,"val":1.5},{"i":1,"j":1,"val":18446744073709551615}]}}})");
    BOOST_CHECK_THROW(API::QuboFile("ragged", json::parse("[[1,2],[3]]").as_array()), std::invalid_argument);
    BOOST_CHECK_THROW(API::QuboFile("text", json::parse(R"([["1"]])").as_array()), std::invalid_argument);
    const auto terms = json::parse(R"([{"idx":[0,0,1],"val":-0.5},{"idx":[1,2,2],"val":2}])").as_array();
    checkBody(API::PolynomialFile("poly", 3, 1, 3, terms),
        R"({"file_name":"poly","file_config":{"polynomial":{"num_variables":3,"min_degree":1,"max_degree":3,"data":[{"idx":[0,0,1],"val":-0.5},{"idx":[1,2,2],"val":2}]}}})");
    checkBody(API::File("model", "objective", {{"num_variables", 2}}),
        R"({"file_name":"model","file_config":{"objective":{"num_variables":2}}})");
    checkBody(API::FilePart("polynomial", {{"data", terms}}),
        R"({"file_config":{"polynomial":{"data":[{"idx":[0,0,1],"val":-0.5},{"idx":[1,2,2],"val":2}]}}})");
}

BOOST_AUTO_TEST_CASE(job_routes_cover_submission_status_metrics_allocations_and_cancellation) {
    using Version = API::MetricsVersion;
    checkRequest(API::CreateJob(), Method::post, "/optimization/v1/jobs");
    checkRequest(API::GetJob("job-1"), Method::get, "/optimization/v1/jobs/job-1");
    checkRequest(API::GetJobStatus("job-1"), Method::get, "/optimization/v1/jobs/job-1/status");
    checkRequest(API::GetJobMetrics("job-1"), Method::get, "/optimization/v1/jobs/job-1/metrics/v2");
    checkRequest(API::GetJobMetrics("job-1", Version::V1), Method::get, "/optimization/v1/jobs/job-1/metrics/v1");
    checkRequest(API::GetJobMetrics("job-1", Version::Legacy), Method::get, "/optimization/v1/jobs/job-1/metrics");
    checkRequest(API::GetAllocations(), Method::get, "/optimization/v1/jobs/allocations");
    checkRequest(API::CancelJob("job-1"), Method::patch, "/optimization/v1/jobs/job-1");
    checkBody(API::CancelJobBody("2026-01-01T00:00:00.123456789Z"),
        R"({"job_status":{"cancelled_at_rfc3339nano":"2026-01-01T00:00:00.123456789Z"}})");
}

BOOST_AUTO_TEST_CASE(dirac1_job_types_and_optional_problem_parameters) {
    checkDirac1Job(API::QuboJob("q", {}), "quadratic_unconstrained_binary_optimization", R"({"qubo_file_id":"q"})");
    checkDirac1Job(API::IsingJob("p", {}), "ising_hamiltonian_optimization", R"({"polynomial_file_id":"p"})");
    checkDirac1Job(API::GraphPartitionJob("g", {}), "graph_partitioning", R"({"graph_file_id":"g"})");
    checkDirac1Job(API::GraphPartitionJob("g", {}, 3, json::value(0.5), json::value(2)),
        "graph_partitioning", R"({"graph_file_id":"g","num_paritions":3,"alpha":0.5,"gamma":2})");

    constexpr auto constrained = "quadratic_linearly_constrained_binary_optimization";
    checkDirac1Job(API::ConstrainedBinaryJob("c", {}, {}), constrained,
        R"({"constraints_file_id":"c","objective_file_id":null})");
    checkDirac1Job(API::ConstrainedBinaryJob("c", "o", {}, json::value(2), json::value(0.125)), constrained,
        R"({"constraints_file_id":"c","objective_file_id":"o","alpha":2,"atol":0.125})");
}

BOOST_AUTO_TEST_CASE(continuous_jobs_require_a_supported_relaxation_schedule) {
    for (unsigned schedule : {1, 2, 3, 4}) {
        BOOST_TEST_CONTEXT("schedule " << schedule) {
            const auto body = API::ContinuousJob("p", 2.5, schedule, {});
            const auto& submission = body.at("job_submission").as_object();
            checkBody(submission.at("problem_config").as_object(),
                R"({"normalized_qudit_hamiltonian_optimization":{"polynomial_file_id":"p"}})");
            const auto& config = submission.at("device_config").as_object().at("dirac-3_normalized_qudit").as_object();
            BOOST_TEST(config.size() == 3U);
            BOOST_TEST(config.at("num_samples").to_number<unsigned>() == 1U);
            BOOST_TEST(config.at("sum_constraint").as_double() == 2.5);
            BOOST_TEST(config.at("relaxation_schedule").to_number<unsigned>() == schedule);
        }
    }
    BOOST_CHECK_THROW(API::ContinuousJob("p", 1, 0, {}), std::invalid_argument);
    BOOST_CHECK_THROW(API::ContinuousJob("p", 1, 5, {}), std::invalid_argument);
}

BOOST_AUTO_TEST_CASE(integer_jobs_preserve_per_variable_levels_and_allow_an_unspecified_schedule) {
    checkBody(API::IntegerJob("p", {2, 5}, std::nullopt, {}),
        R"({"job_submission":{"problem_config":{"qudit_hamiltonian_optimization":{"polynomial_file_id":"p"}},"device_config":{"dirac-3_qudit":{"num_levels":[2,5],"num_samples":1}}}})");
}

BOOST_AUTO_TEST_CASE(dirac3s_jobs_carry_sampling_options_and_metadata) {
    API::Dirac3Options options;
    options.dirac3s = true;
    options.job.numSamples = 5;
    options.job.name = "experiment";
    options.job.tags = {"batch", "test"};
    options.meanPhotonNumber = 0.0005;
    options.quantumFluctuationCoefficient = 25;

    checkBody(API::ContinuousJob("p", 1, 4, options), R"({
        "job_submission":{
            "problem_config":{"normalized_qudit_hamiltonian_optimization":{"polynomial_file_id":"p"}},
            "device_config":{"dirac-3s":{"sum_constraint":1,"relaxation_schedule":4,"mean_photon_number":0.0005,
                                       "quantum_fluctuation_coefficient":25,"num_samples":5}},
            "job_name":"experiment","job_tags":["batch","test"]
        }
    })");
    checkBody(API::IntegerJob("p", {3}, 2, options), R"({
        "job_submission":{
            "problem_config":{"qudit_hamiltonian_optimization":{"polynomial_file_id":"p"}},
            "device_config":{"dirac-3s":{"num_levels":[3],"relaxation_schedule":2,"mean_photon_number":0.0005,
                                       "quantum_fluctuation_coefficient":25,"num_samples":5}},
            "job_name":"experiment","job_tags":["batch","test"]
        }
    })");
}
