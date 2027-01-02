package com.projectgee.scripts;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

/** Run from the repository root with JDK 21. */
public final class ScriptsTestShTest {
    public static void main(String[] args) throws Exception {
        Path tmp = Files.createTempDirectory("logic test ");
        try {
            check(tmp, false, 2, "Usage:", "invalid");
            check(tmp, true, 1, "Missing local clone of GeeBackendService");
            check(tmp, false, 0, "GeeAgentBusinessLogicImpl checks passed");
        } finally {
            Files.delete(tmp);
        }
    }

    private static void check(Path tmp, boolean missing, int status, String expected, String... args)
            throws Exception {
        var command = new ArrayList<>(List.of("bash", "scripts/test.sh"));
        command.addAll(List.of(args));
        var builder = new ProcessBuilder(command).redirectErrorStream(true);
        builder.environment().put("TMPDIR", tmp.toString());
        if (missing) builder.environment().put("GEE_SOURCES", tmp.toString());
        var process = builder.start();
        String output = process.inputReader().lines().collect(java.util.stream.Collectors.joining("\n"));
        int actual = process.waitFor();
        if (actual != status || !output.contains(expected)) {
            throw new AssertionError("Expected " + status + " and " + expected + ", got " + actual + "\n" + output);
        }
        try (var files = Files.list(tmp)) {
            if (files.findAny().isPresent()) throw new AssertionError("Leaked build files");
        }
    }
}
