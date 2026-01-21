@rem Gradle wrapper script for Windows

@if "%DEBUG%"=="" @echo off

setlocal

set DIRNAME=%~dp0
if "%DIRNAME%"=="" set DIRNAME=.

set APP_BASE_NAME=%~n0
set APP_HOME=%DIRNAME%

set WRAPPER_JAR=%APP_HOME%\gradle\wrapper\gradle-wrapper.jar

if not exist "%WRAPPER_JAR%" (
    echo Error: Could not find gradle-wrapper.jar
    echo Please run 'gradle wrapper' or download the Gradle wrapper files
    exit /b 1
)

set JAVA_EXE=java
if defined JAVA_HOME (
    set JAVA_EXE=%JAVA_HOME%\bin\java.exe
)

"%JAVA_EXE%" -jar "%WRAPPER_JAR%" %*

endlocal
