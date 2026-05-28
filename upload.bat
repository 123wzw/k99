@echo off
REM Upload firmware to Arduino Due
pio run -e due -t upload
echo.
echo Upload complete!
echo To monitor: pio device monitor -e due
