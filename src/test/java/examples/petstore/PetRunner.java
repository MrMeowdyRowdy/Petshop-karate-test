package examples.petstore;

import com.intuit.karate.Runner;
import com.intuit.karate.Results;
import net.masterthought.cucumber.Configuration;
import net.masterthought.cucumber.ReportBuilder;
import org.apache.commons.io.FileUtils;
import org.junit.jupiter.api.Test;

import java.io.File;
import java.util.Collection;
import java.util.List;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

class PetRunner {

    @Test
    void runAllWithCucumberReport() {
        // -Dkarate.options="--tags @smoke" narrows the run; -Dkarate.env=local|public picks the target.
        // @public-only scenarios assert behaviour seen on petstore.swagger.io, not verified on the Docker image.
        boolean local = "local".equals(System.getProperty("karate.env"));
        Results results = Runner.path("classpath:examples/petstore")
                .tags(local ? new String[]{"~@public-only"} : new String[0])
                .outputCucumberJson(true)
                .parallel(4);

        // report first, so a failing run still publishes it
        generateReport(results.getReportDir());
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    private static void generateReport(String karateOutputPath) {
        Collection<File> jsonFiles = FileUtils.listFiles(new File(karateOutputPath), new String[]{"json"}, true);
        List<String> jsonPaths = jsonFiles.stream()
                .map(File::getAbsolutePath)
                .collect(Collectors.toList());

        assertFalse(jsonPaths.isEmpty(), "No Cucumber JSON files found for report generation");

        Configuration config = new Configuration(new File("target"), "Petshop-karate-test");
        ReportBuilder reportBuilder = new ReportBuilder(jsonPaths, config);
        reportBuilder.generateReports();
    }
}
