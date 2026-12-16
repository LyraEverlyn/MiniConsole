using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Text;

namespace MiniConsole.Views
{
    public static class ConsoleRenderer
    {
        private static bool _isProgressBarActive;
        private static readonly Stopwatch UiThrottleTimer = Stopwatch.StartNew();

        public static void PrintBanner(string logPath, bool removeTags, int pollIntervalMs)
        {
            Console.ForegroundColor = ConsoleColor.Green;
            Console.WriteLine($"[Target Log]   : {logPath}");
            Console.WriteLine($"[Strip Tags]   : {removeTags} | [Poll Interval]: {pollIntervalMs}ms \n");
            Console.WriteLine("[Ready] Waiting for new log lines. Start the Lua script now.");
            Console.ResetColor();
        }

        public static void PrintSystemEvent(string message, ConsoleColor color = ConsoleColor.Magenta)
        {
            ClearProgressBarLine();
            Console.ForegroundColor = color;
            Console.WriteLine(message);
            Console.ResetColor();
        }

        public static void PrintWarning(string message)
        {
            ClearProgressBarLine();
            Console.ForegroundColor = ConsoleColor.Yellow;
            Console.WriteLine($"[Warning] {message}");
            Console.ResetColor();
        }

        public static void PrintError(string message)
        {
            ClearProgressBarLine();
            Console.ForegroundColor = ConsoleColor.Red;
            Console.WriteLine($"[Error] {message}");
            Console.ResetColor();
        }

        public static void PrintStandardLog(string rawLine, string displayLine)
        {
            ClearProgressBarLine();

            if (rawLine.Contains("[error]", StringComparison.OrdinalIgnoreCase) ||
                displayLine.Contains("Error", StringComparison.OrdinalIgnoreCase))
            {
                Console.ForegroundColor = ConsoleColor.Red;
            }
            else if (rawLine.Contains("[global]", StringComparison.OrdinalIgnoreCase))
            {
                Console.ForegroundColor = ConsoleColor.White;
            }
            else
            {
                Console.ForegroundColor = ConsoleColor.Gray;
            }

            Console.WriteLine(displayLine);
            Console.ResetColor();
        }

        public static void RenderProgressBar(long current, long total, long found, long written,
            double seconds, bool final)
        {
            if (!final && current != 0 && UiThrottleTimer.ElapsedMilliseconds < 100) return;
            UiThrottleTimer.Restart();

            double fraction = Math.Clamp((double)current / total, 0, 1);
            int width = Console.IsOutputRedirected ? 120 : Math.Max(1, Console.WindowWidth - 1);
            string line = $"{fraction:P1} | Found {found:N0} | Written {written:N0}";
            string scan = $" | Scan {current:N0}/{total:N0}";
            if (line.Length + scan.Length <= width) line += scan;
            if (seconds > 0 && current > 0)
            {
                double rate = current / seconds;
                string speed = $" | {rate:N0} ID/s";
                if (line.Length + speed.Length <= width) line += speed;
                string eta = final ? $" | {seconds:F1}s" : $" | ETA {Math.Ceiling((total - current) / rate):N0}s";
                if (line.Length + eta.Length <= width) line += eta;
            }

            int size = Math.Min(24, width - line.Length - 3);
            if (size >= 8)
            {
                int filled = (int)(fraction * size);
                line = "[" + new string('█', filled) + new string('░', size - filled) + "] " + line;
            }
            if (Console.IsOutputRedirected)
            {
                Console.WriteLine(line);
                return;
            }
            Console.ForegroundColor = ConsoleColor.Cyan;
            Console.Write("\r" + (line.Length > width ? line[..width] : line.PadRight(width)));
            Console.ResetColor();
            _isProgressBarActive = true;
            if (final) ClearProgressBarLine();
        }

        public static void ClearProgressBarLine()
        {
            if (_isProgressBarActive)
            {
                Console.WriteLine();
                _isProgressBarActive = false;
            }
        }
    }
}
