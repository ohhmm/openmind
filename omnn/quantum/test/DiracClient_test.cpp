#define BOOST_TEST_MODULE DiracClient test
#include <omnn/quantum/DiracClient.h>

#include <boost/test/unit_test.hpp>

#include <chrono>
#include <cmath>
#include <cstdlib>
#include <thread>

static boost::test_tools::assertion_result hasQciCredentials(boost::unit_test::test_unit_id) {
    const auto* token = std::getenv("QCI_TOKEN");
    boost::test_tools::assertion_result result(token && *token);
    if (!result)
        result.message() << "QCI_TOKEN is unset or empty";
    return result;
}

BOOST_AUTO_TEST_CASE (constructs_when_secrets_are_available,
                     *boost::unit_test::precondition(hasQciCredentials)) {
    BOOST_REQUIRE_NO_THROW(omnn::quantum::DiracClient client);
}

BOOST_AUTO_TEST_CASE (solves_on_physical_dirac3,
                     *boost::unit_test::precondition(hasQciCredentials)) {
    using omnn::quantum::DiracClient;
    using omnn::quantum::DiracRestAPI;
    namespace json = boost::json;
    using namespace std::chrono_literals;

    // On x + y = 1, minimizing (x - y)^2 gives energy zero at x = y = 0.5.
    const auto problem = DiracRestAPI::PolynomialFile("openmind-dirac3-test", 2, 2, 2, {
        json::object{{"idx", {1, 1}}, {"val", 1}},
        json::object{{"idx", {1, 2}}, {"val", -2}},
        json::object{{"idx", {2, 2}}, {"val", 1}}
    });
    DiracClient client;
    const auto upload = json::parse(client.UploadProblem(json::serialize(problem)));
    const std::string fileId(upload.as_object().at("file_id").as_string());
    const auto submission = json::parse(client.CreateJob(DiracRestAPI::ContinuousJob(fileId, 1, 1, {})));
    const std::string jobId(submission.as_object().at("job_id").as_string());
    BOOST_TEST_MESSAGE("QCi Dirac-3 job " << jobId);

    const auto deadline = std::chrono::steady_clock::now() + 5min;
    std::string status;
    do {
        status = client.PollJobStatus(jobId);
        if (status == "COMPLETED" || status == "ERRORED" || status == "CANCELLED" || status == "FAILED")
            break;
        std::this_thread::sleep_for(2s);
    } while (std::chrono::steady_clock::now() < deadline);
    BOOST_REQUIRE_EQUAL(status, "COMPLETED");

    const auto result = json::parse(client.GetJobResult(jobId));
    const auto& config = result.as_object().at("file_config").as_object();
    BOOST_REQUIRE_EQUAL(config.size(), 1);
    const auto& samples = config.begin()->value().as_object();
    const auto& solutions = samples.at("solutions").as_array();
    BOOST_REQUIRE_EQUAL(solutions.size(), 1);
    const auto& solution = solutions.front().as_array();
    BOOST_REQUIRE_EQUAL(solution.size(), 2);
    const auto x = solution[0].to_number<double>();
    const auto y = solution[1].to_number<double>();
    BOOST_TEST(x >= 0.0);
    BOOST_TEST(y >= 0.0);
    BOOST_TEST(std::abs(x + y - 1.0) < 1e-5);
    const auto energy = (x - y) * (x - y);
    BOOST_TEST_MESSAGE("Dirac-3 solution (" << x << ", " << y << "), objective " << energy);
    // The sample is stochastic. Require an objective within 0.1 of the optimum.
    BOOST_TEST(energy < 0.1);

    const auto metrics = json::parse(client.Send(DiracRestAPI::GetJobMetrics(jobId)));
    const auto& times = metrics.as_object().at("job_metrics").as_object().at("time_ns").as_object();
    const auto& devices = times.at("device").as_object();
    const auto& device = devices.at("dirac-3_normalized_qudit").as_object();
    const auto& runtimes = device.at("samples").as_object().at("runtime").as_array();
    BOOST_REQUIRE_EQUAL(runtimes.size(), 1);
    const auto runtime = runtimes.front().to_number<std::uint64_t>();
    BOOST_TEST_MESSAGE("Dirac-3 sample runtime " << runtime << " ns");
    BOOST_TEST(runtime > 0u);
}
