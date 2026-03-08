<?php

/**
 * Patches hyde/realtime-compiler ConsoleOutput::parseDate() to gracefully
 * handle non-date strings in server log lines instead of crashing.
 *
 * Bug: microserve outputs lines like "[49202] ..." where the bracketed value
 * is a connection ID, not a timestamp. The unpatched parseDate() feeds that
 * directly to Carbon::parse(), which throws and kills the serve process.
 *
 * Can be removed once hydephp/realtime-compiler ships a fix upstream.
 */

$file = __DIR__ . '/../vendor/hyde/realtime-compiler/src/ConsoleOutput.php';

if (!file_exists($file)) {
    return;
}

$content = file_get_contents($file);

$needle = 'return Carbon::parse(Str::betweenFirst($line, \'[\', \']\'));';

// Already patched or line not found — nothing to do.
if (!str_contains($content, $needle)) {
    return;
}

$replacement = <<<'PHP'
try {
            return Carbon::parse(Str::betweenFirst($line, '[', ']'));
        } catch (\Exception $e) {
            return Carbon::now();
        }
PHP;

file_put_contents($file, str_replace($needle, $replacement, $content));
