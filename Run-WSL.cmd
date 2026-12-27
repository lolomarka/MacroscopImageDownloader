@echo off
pushd "%~dp0"
wsl.exe -d Debian --exec bash ./run-wsl.sh
popd
