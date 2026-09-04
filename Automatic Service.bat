@echo off
setlocal enabledelayedexpansion
title Root Assist by rico v1.0
color 0A

:: ============================================================
:: ROOT ASSIST by rico
:: v1.0 - auto flow edition
:: Semi-automated root flow helper.
::
:: Automates: pushing boot.img, installing the manager APK,
:: pulling the patched image, rebooting to bootloader, flashing,
:: waiting for the device, and verifying root.
::
:: It does NOT patch anything itself and does NOT automate the
:: manager app's UI - you tap "Patch" yourself, on your phone.
::
:: Requires: adb.exe and fastboot.exe (official Android
:: platform-tools) in this folder or in PATH.
:: Press Q anytime during a "waiting" screen to cancel safely.
:: ============================================================

set WORKDIR=%~dp0
set DEVICE_DL=/sdcard/Download

set "RAWTIME=%TIME: =0%"
set "RAWTIME=%RAWTIME::=-%"
set "RAWTIME=%RAWTIME:.=-%"
set "TSTAMP=%RAWTIME%_%RANDOM%"
set "LOGFILE=%WORKDIR%rootassist_log_%TSTAMP%.txt"

set ST1=[ ] Step 1: Device connection
set ST2=[ ] Step 2: Manager push / install
set ST3=[ ] Step 3: Pull patched image
set ST4=[ ] Step 4: Flash + reboot
set ST5=[ ] Step 5: Root verify

set STU1=[ ] Step 1: Device connection
set STU2=[ ] Step 2: Bootloader unlock

set STR1=[ ] Step 1: Device connection
set STR2=[ ] Step 2: Restore stock boot.img

set "HEADERSHOWN="

echo ============================================================ > "%LOGFILE%"
echo  ROOT ASSIST by rico - session log >> "%LOGFILE%"
echo  Started: %DATE% %TIME% >> "%LOGFILE%"
echo ============================================================ >> "%LOGFILE%"

goto CHECKTOOLS

:LOG
echo [%TIME%] %~1 >> "%LOGFILE%"
exit /b

:PRINTHEADER
if not defined HEADERSHOWN (
    echo ============================================================
    echo                  ROOT ASSIST by rico  (v1.0)
    echo ============================================================
    set "HEADERSHOWN=1"
)
if /i "%MODE%"=="UNLOCK" (
    echo  !STU1!
    echo  !STU2!
) else if /i "%MODE%"=="UNROOT" (
    echo  !STR1!
    echo  !STR2!
) else (
    echo  !ST1!
    echo  !ST2!
    echo  !ST3!
    echo  !ST4!
    echo  !ST5!
)
echo ============================================================
echo.
exit /b

:CHECKTOOLS
where adb >nul 2>nul
if %errorlevel% neq 0 (
    echo [!] adb.exe not found in PATH or current folder.
    echo     Get official platform-tools from:
    echo     https://developer.android.com/tools/releases/platform-tools
    pause
    exit /b
)
where fastboot >nul 2>nul
if %errorlevel% neq 0 (
    echo [!] fastboot.exe not found in PATH or current folder.
    echo     Get official platform-tools from:
    echo     https://developer.android.com/tools/releases/platform-tools
    pause
    exit /b
)
call :LOG "Tools check OK (adb + fastboot found)"
goto MENU

:MENU
echo ============================================================
echo                  ROOT ASSIST by rico  (v1.0)
echo ============================================================
echo.
echo   [1] Unlock Bootloader
echo   [2] Root
echo   [3] Unroot
echo   [Q] Quit
echo.
set "menuchoice="
set /p menuchoice="Select an option: "
if /i "%menuchoice%"=="1" (
    set MODE=UNLOCK
    call :LOG "User selected: Unlock Bootloader"
    cls
    set "HEADERSHOWN="
    goto STEP1
)
if /i "%menuchoice%"=="2" (
    set MODE=ROOT
    call :LOG "User selected: Root"
    cls
    set "HEADERSHOWN="
    goto STEP1
)
if /i "%menuchoice%"=="3" (
    set MODE=UNROOT
    call :LOG "User selected: Unroot"
    cls
    set "HEADERSHOWN="
    goto STEP1
)
if /i "%menuchoice%"=="Q" (
    echo Goodbye, boss!
    exit /b
)
echo [!] Invalid choice.
echo.
goto MENU

:STEP1
call :PRINTHEADER
echo   STEP 1: Waiting for device...
echo.
echo [*] Plug in your phone and enable USB debugging if prompted.
echo     Checking every 2 seconds. Press Q to cancel, R to reset adb.
echo.
set DEVICE_READY=
set FOUNDSERIAL=
set DEVCOUNT=0
set UNAUTHFOUND=
set /a WAITDEVCOUNT=0

:WAITDEV
set DEVICE_READY=
set DEVCOUNT=0
set UNAUTHFOUND=
for /f "skip=1 tokens=1,2" %%A in ('adb devices') do (
    if "%%B"=="device" (
        set /a DEVCOUNT+=1
        set DEVICE_READY=1
        set FOUNDSERIAL=%%A
    )
    if "%%B"=="unauthorized" set UNAUTHFOUND=1
)

if defined UNAUTHFOUND if not defined DEVICE_READY (
    echo.
    echo [!] Device plugged in but UNAUTHORIZED - check your phone
    echo     screen and tap "Allow USB debugging", then wait.
    choice /c CQ /n /t 2 /d C >nul
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user.
        call :LOG "Cancelled at Step 1 (unauthorized device)"
        pause
        exit /b
    )
    goto WAITDEV
)

if defined DEVICE_READY if !DEVCOUNT! GTR 1 (
    echo.
    echo [!] Multiple devices detected ^(!DEVCOUNT!^). Please disconnect
    echo     extra devices/emulators and keep only the target phone.
    choice /c CQ /n /t 2 /d C >nul
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user.
        call :LOG "Cancelled at Step 1 (multiple devices)"
        pause
        exit /b
    )
    goto WAITDEV
)

if not defined DEVICE_READY (
    set /a WAITDEVCOUNT+=1
    set /a WAITDEVMOD=WAITDEVCOUNT %% 15
    if !WAITDEVMOD!==0 (
        echo.
        echo [*] Still not detected. If you're sure it's plugged in and
        echo     USB debugging is on, press R to reset adb and retry.
    ) else (
        echo|set /p="."
    )
    choice /c CQR /n /t 2 /d C >nul
    if errorlevel 3 (
        echo.
        echo [*] Resetting adb...
        adb kill-server >nul 2>nul
        timeout /t 1 >nul
        adb start-server >nul 2>nul
        call :LOG "Step 1 - adb reset by user (R)"
        goto WAITDEV
    )
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user.
        call :LOG "Cancelled at Step 1 (no device)"
        pause
        exit /b
    )
    goto WAITDEV
)

echo.
echo [+] Device connected: %FOUNDSERIAL% - SUCCESSFULLY CONNECTED!
set ST1=[OK] Step 1: Device connected ^(%FOUNDSERIAL%^)
set STU1=[OK] Step 1: Device connected ^(%FOUNDSERIAL%^)
set STR1=[OK] Step 1: Device connected ^(%FOUNDSERIAL%^)
call :LOG "Step 1 done - device %FOUNDSERIAL% connected"
timeout /t 2 >nul
if /i "%MODE%"=="UNLOCK" goto UNLOCKFLOW
if /i "%MODE%"=="UNROOT" goto UNROOTFLOW
goto STEP2SELECT

:UNLOCKFLOW
call :PRINTHEADER
echo   STEP 2: Unlock bootloader
echo.
echo  Device: %FOUNDSERIAL%
echo.
echo [!] WARNING: Unlocking the bootloader will FACTORY RESET this
echo     device - ALL DATA WILL BE ERASED. Back up anything important
echo     on the phone first.
echo.
set "unlockconfirm="
set /p unlockconfirm="Type YES to continue and unlock the bootloader: "
if /i not "%unlockconfirm%"=="YES" (
    echo.
    echo [*] Cancelled. Bootloader not touched.
    call :LOG "Unlock cancelled by user before starting"
    pause
    goto MENU
)

echo.
echo [*] Rebooting to bootloader...
adb -s %FOUNDSERIAL% reboot bootloader
call :LOG "Unlock - rebooting to bootloader"
echo [*] Waiting for device in fastboot mode... Press Q to cancel.
:WAITFBU
fastboot devices | findstr . >nul
if errorlevel 1 (
    choice /c CQ /n /t 2 /d C >nul
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user. Device may still be in bootloader mode -
        echo     reboot it manually if needed.
        call :LOG "Cancelled at Unlock (waiting for fastboot)"
        pause
        exit /b
    )
    goto WAITFBU
)
echo [+] Device detected in fastboot.
echo.
echo [*] Waiting 5s for fastboot to stabilize...
timeout /t 5 >nul
echo [*] Sending unlock command...
fastboot -s %FOUNDSERIAL% flashing unlock
if %errorlevel% neq 0 (
    echo [*] "flashing unlock" not supported, trying legacy "oem unlock"...
    timeout /t 5 >nul
    fastboot -s %FOUNDSERIAL% oem unlock
)
echo.
echo [!] Check your phone screen now - it may show an unlock confirmation.
echo     Use the Volume keys to select YES/Confirm, then Power to accept.
echo     If nothing shows up, some devices unlock immediately instead.
echo.
pause
call :LOG "Unlock - unlock command sent, waiting on user device confirmation"

echo.
echo [*] Waiting for device to come back online (this can take a while
echo     if it's doing a factory reset - be patient)...
adb wait-for-device
echo [+] Device is back online.
set STU2=[OK] Step 2: Bootloader unlock command sent
call :LOG "Unlock flow finished - device back online"

echo.
echo [+] Done. Verify by checking your bootloader screen, or run
echo     "fastboot getvar unlocked" while in fastboot mode.
echo     Note: device data was wiped - you'll need to redo initial
echo     setup and re-enable USB debugging before rooting.
echo.
set "continueroot="
set /p continueroot="Continue straight into the Root flow now? (Y/N): "
if /i "%continueroot%"=="Y" (
    set MODE=ROOT
    call :LOG "Continuing to Root flow after unlock"
    cls
    set "HEADERSHOWN="
    goto STEP1
)
echo Goodbye, boss!
pause
exit /b

:UNROOTFLOW
call :PRINTHEADER
echo   STEP 2: Restore stock boot.img ^(unroot^)
echo.
echo [*] Scanning folder for a stock boot.img to restore...
echo.

set STOCKCOUNT=0
for /L %%I in (1,1,10) do set "STOCKFILE%%I="

if exist "%WORKDIR%boot.img" (
    set /a STOCKCOUNT+=1
    set "STOCKFILE!STOCKCOUNT!=%WORKDIR%boot.img"
    echo  [!STOCKCOUNT!] boot.img ^(auto-detected^)
)
for %%A in ("%WORKDIR%*.img") do (
    set "FIMG=%%~nxA"
    if /i not "!FIMG!"=="boot.img" (
        echo !FIMG! | findstr /I "patched" >nul
        if errorlevel 1 (
            set /a STOCKCOUNT+=1
            set "STOCKFILE!STOCKCOUNT!=%%A"
            echo  [!STOCKCOUNT!] !FIMG!
        )
    )
)

set "stockimg="
if !STOCKCOUNT!==0 (
    echo  ^(none found^)
    echo.
    echo [!] No stock boot.img found next to this script.
    set /p stockimg="Drag and drop your ORIGINAL stock boot.img here, then press ENTER: "
    set "stockimg=!stockimg:"=!"
    if not exist "!stockimg!" (
        echo [!] File not found: !stockimg!
        pause
        goto UNROOTFLOW
    )
) else if !STOCKCOUNT!==1 (
    set "stockimg=!STOCKFILE1!"
    echo.
    echo [+] Auto-selected: boot.img
) else (
    echo.
    set /p stockchoice="Select which file is the stock boot.img: "
    set "stockimg=!STOCKFILE%stockchoice%!"
    if not defined stockimg (
        echo [!] Invalid choice.
        pause
        goto UNROOTFLOW
    )
)

for %%Z in ("!stockimg!") do set STOCKSIZE=%%~zZ
if !STOCKSIZE! LSS 1000000 (
    echo.
    echo [!] Warning: this file is only !STOCKSIZE! bytes - that looks too
    echo     small for a real boot.img. Make sure you picked the right file.
    set /p sizeconfirm3="Continue anyway? (Y/N): "
    if /i not "!sizeconfirm3!"=="Y" goto UNROOTFLOW
)

echo.
echo [!] This will overwrite your boot partition with the file above,
echo     removing root ^(KernelSU/Magisk/APatch^). Make sure this is
echo     really your device's ORIGINAL, unpatched stock boot.img.
set "unrootconfirm="
set /p unrootconfirm="Type YES to continue: "
if /i not "%unrootconfirm%"=="YES" (
    echo.
    echo [*] Cancelled. Nothing flashed.
    call :LOG "Unroot cancelled by user before flashing"
    pause
    goto MENU
)

echo.
echo [*] Rebooting to bootloader...
adb -s %FOUNDSERIAL% reboot bootloader
call :LOG "Unroot - rebooting to bootloader"
echo [*] Waiting for device in fastboot mode... Press Q to cancel.
:WAITFBR
fastboot devices | findstr . >nul
if errorlevel 1 (
    choice /c CQ /n /t 2 /d C >nul
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user. Device may still be in bootloader mode -
        echo     reboot it manually if needed.
        call :LOG "Cancelled at Unroot (waiting for fastboot)"
        pause
        exit /b
    )
    goto WAITFBR
)
echo [+] Device detected in fastboot.

echo.
echo [*] Waiting 5s for fastboot to stabilize...
timeout /t 5 >nul
echo [*] Flashing stock boot partition...
fastboot -s %FOUNDSERIAL% flash boot "!stockimg!"
if %errorlevel% neq 0 (
    echo [!] Flash command reported an error. Check output above.
    call :LOG "Unroot FAILED - flash error"
    pause
    exit /b
)
echo [+] flashed stock boot.img
set STR2=[OK] Step 2: Stock boot.img restored
call :LOG "Unroot - flashed stock boot image"

echo.
echo [*] Rebooting device...
timeout /t 5 >nul
fastboot -s %FOUNDSERIAL% reboot
call :LOG "Unroot - reboot sent"

echo.
echo [*] Waiting for device to come back online...
adb wait-for-device
echo [+] Device is back online.

echo.
echo [*] Checking root status...
adb -s %FOUNDSERIAL% shell su -c id >nul 2>&1
if %errorlevel%==0 (
    echo [!] "su" still responded - root may still be active. If you
    echo     expected a full unroot, double-check you flashed the
    echo     correct stock boot.img for your device.
    call :LOG "Unroot - su still responded after flash"
) else (
    echo [+] UNROOTED - su is no longer accessible.
    call :LOG "Unroot done - su no longer accessible"
)
echo.
call :LOG "Unroot flow finished"
pause
goto MENU

:STEP2SELECT
call :PRINTHEADER
echo   STEP 2: Scanning folder for root manager APKs...
echo.
set APKCOUNT=0
for /L %%I in (1,1,20) do (
    set "APKFILE%%I="
    set "APKLABEL%%I="
)
for %%A in ("%WORKDIR%*.apk") do (
    set "FNAME=%%~nxA"
    set "LABEL=Unknown"
    echo !FNAME! | findstr /I "next" >nul && set "LABEL=KernelSU-Next"
    if "!LABEL!"=="Unknown" (
        echo !FNAME! | findstr /I "kernelsu ksu" >nul && set "LABEL=KernelSU"
    )
    if "!LABEL!"=="Unknown" (
        echo !FNAME! | findstr /I "magisk" >nul && set "LABEL=Magisk"
    )
    if "!LABEL!"=="Unknown" (
        echo !FNAME! | findstr /I "apatch" >nul && set "LABEL=APatch"
    )
    set /a APKCOUNT+=1
    set "APKFILE!APKCOUNT!=%%A"
    set "APKLABEL!APKCOUNT!=!LABEL!"
    echo  [!APKCOUNT!] !LABEL! - !FNAME!
)

if %APKCOUNT%==0 (
    echo.
    echo [!] No .apk files found in this folder.
    echo     Put the manager APK^(s^) next to this script and try again.
    call :LOG "Step 2 aborted - no APKs found"
    pause
    exit /b
)

echo.
set /p apkchoice="Select which manager APK to install: "
set "MANAGER=!APKLABEL%apkchoice%!"
set "apkpath=!APKFILE%apkchoice%!"

if not defined apkpath (
    echo [!] Invalid choice.
    pause
    goto STEP2SELECT
)

for %%Z in ("!apkpath!") do set APKSIZE=%%~zZ
if "!APKSIZE!"=="0" (
    echo.
    echo [!] Selected APK is 0 bytes / looks corrupted: !apkpath!
    echo     Re-download it and try again.
    call :LOG "Step 2 aborted - 0 byte APK selected"
    pause
    goto STEP2SELECT
)

echo.
echo [+] Selected manager: %MANAGER%
call :LOG "Step 2 - selected manager: %MANAGER% (%apkpath%)"
timeout /t 1 >nul
goto STEP2PUSH

:STEP2PUSH
call :PRINTHEADER
echo   STEP 2: Push boot.img + install %MANAGER%
echo.
echo [*] Scanning folder for boot.img / init_boot.img...
echo.

set BOOTFOUND=
set BIMGCOUNT=0
for /L %%I in (1,1,10) do set "BIMGFILE%%I="

if exist "%WORKDIR%boot.img" (
    set /a BIMGCOUNT+=1
    set "BIMGFILE!BIMGCOUNT!=%WORKDIR%boot.img"
    echo  [!BIMGCOUNT!] boot.img ^(auto-detected^)
)
if exist "%WORKDIR%init_boot.img" (
    set /a BIMGCOUNT+=1
    set "BIMGFILE!BIMGCOUNT!=%WORKDIR%init_boot.img"
    echo  [!BIMGCOUNT!] init_boot.img ^(auto-detected^)
)
for %%A in ("%WORKDIR%*.img") do (
    set "FIMG=%%~nxA"
    if /i not "!FIMG!"=="boot.img" if /i not "!FIMG!"=="init_boot.img" (
        set /a BIMGCOUNT+=1
        set "BIMGFILE!BIMGCOUNT!=%%A"
        echo  [!BIMGCOUNT!] !FIMG!
    )
)

if !BIMGCOUNT!==1 (
    set "bootimg=!BIMGFILE1!"
    echo.
    echo [+] Auto-selected: !bootimg!
    goto STEP2PUSHVERIFY
)

if !BIMGCOUNT! GTR 1 (
    echo.
    set /p bimgchoice="Multiple .img files found - select which one to push: "
    set "bootimg=!BIMGFILE%bimgchoice%!"
    if not defined bootimg (
        echo [!] Invalid choice.
        pause
        goto STEP2PUSH
    )
    goto STEP2PUSHVERIFY
)

echo  ^(none found^)
echo.
echo [!] No .img file found next to this script.
set /p bootimg="Drag and drop your boot.img here, then press ENTER: "
set bootimg=%bootimg:"=%
if not exist "%bootimg%" (
    echo [!] File not found: %bootimg%
    pause
    goto STEP2PUSH
)

:STEP2PUSHVERIFY
for %%Z in ("%bootimg%") do set BOOTSIZE=%%~zZ
if !BOOTSIZE! LSS 1000000 (
    echo.
    echo [!] Warning: this file is only !BOOTSIZE! bytes - that looks too
    echo     small for a real boot.img. Make sure you picked the right file.
    set /p sizeconfirm="Continue anyway? (Y/N): "
    if /i not "!sizeconfirm!"=="Y" goto STEP2PUSH
)

echo.
echo [*] Pushing boot.img to device...
adb -s %FOUNDSERIAL% push "%bootimg%" %DEVICE_DL%/boot.img
if %errorlevel% neq 0 (
    echo [!] Push failed. Check USB connection / adb authorization.
    echo [!] Error details shown above.
    call :LOG "Step 2 FAILED - push error (exit code: %errorlevel%)"
    pause
    exit /b
)
echo [+] pushed boot.img
call :LOG "Step 2 - boot.img pushed (!BOOTSIZE! bytes)"
echo.

echo [*] Installing %MANAGER%...
adb -s %FOUNDSERIAL% install -r "%apkpath%"
if %errorlevel% neq 0 (
    echo [!] Install failed. Check the APK or device screen for prompts.
    echo [!] Error details shown above.
    call :LOG "Step 2 FAILED - install error (exit code: %errorlevel%)"
    pause
    exit /b
)
echo [+] installed %MANAGER%
set ST2=[OK] Step 2: %MANAGER% pushed + installed
call :LOG "Step 2 done - %MANAGER% installed"
timeout /t 2 >nul
goto STEP3

:STEP3
call :PRINTHEADER
echo   STEP 3: Waiting for patched image...
echo.
echo [*] Go to your phone now:
echo     1. Open %MANAGER%
echo     2. Select boot.img from the Download folder
echo     3. Tap Patch
echo.
echo [*] This will auto-detect the new file once patching finishes.
echo     Press Q to cancel.
echo.

adb -s %FOUNDSERIAL% shell "ls -t %DEVICE_DL%" > "%TEMP%\rootassist_baseline.txt" 2>nul

set NEWESTFILE=
set /a PATCHWAIT=0
:WAITPATCH
adb -s %FOUNDSERIAL% shell "ls -t %DEVICE_DL%" > "%TEMP%\rootassist_current.txt" 2>nul
for /f "usebackq delims=" %%F in ("%TEMP%\rootassist_current.txt") do (
    if not defined NEWESTFILE (
        set "CAND=%%F"
        if /i not "!CAND!"=="boot.img" (
            findstr /x /c:"!CAND!" "%TEMP%\rootassist_baseline.txt" >nul
            if errorlevel 1 (
                set "NEWESTFILE=!CAND!"
            )
        )
    )
)
if not defined NEWESTFILE (
    set /a PATCHWAIT+=1
    set /a PATCHSECS=PATCHWAIT*2
    set /a MODCHECK=PATCHWAIT %% 15
    if !MODCHECK!==0 (
        echo.
        echo [*] Still waiting... ^(!PATCHSECS!s elapsed^) - did you tap Patch on the phone?
    ) else (
        echo|set /p="."
    )
    choice /c CQ /n /t 2 /d C >nul
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user. Nothing pulled or flashed.
        call :LOG "Cancelled at Step 3 (waiting for patch)"
        pause
        exit /b
    )
    goto WAITPATCH
)
del "%TEMP%\rootassist_baseline.txt" >nul 2>nul
del "%TEMP%\rootassist_current.txt" >nul 2>nul

echo.
echo [+] Patched file detected: !NEWESTFILE!

set MATCHOK=
if /i "%MANAGER%"=="Magisk" (echo !NEWESTFILE! | findstr /I "magisk" >nul && set MATCHOK=1)
if /i "%MANAGER%"=="KernelSU" (echo !NEWESTFILE! | findstr /I "kernelsu ksu" >nul && set MATCHOK=1)
if /i "%MANAGER%"=="KernelSU-Next" (echo !NEWESTFILE! | findstr /I "kernelsu ksu next" >nul && set MATCHOK=1)
if /i "%MANAGER%"=="APatch" (echo !NEWESTFILE! | findstr /I "apatch patch" >nul && set MATCHOK=1)
if not defined MATCHOK (
    echo [!] Note: this filename doesn't obviously match %MANAGER%.
    echo     Double-check it's really the file you expect.
)

echo.
echo [*] Pulling patched image...
adb -s %FOUNDSERIAL% pull "%DEVICE_DL%/!NEWESTFILE!" "%WORKDIR%!NEWESTFILE!"
if %errorlevel% neq 0 (
    echo [!] Pull failed. Aborting.
    echo [!] Error details shown above.
    call :LOG "Step 3 FAILED - pull error (exit code: %errorlevel%)"
    pause
    exit /b
)
set flashimg=%WORKDIR%!NEWESTFILE!
if not exist "!flashimg!" (
    echo [!] Pull reported success but the file isn't here locally.
    echo     Something went wrong - aborting before flashing anything.
    call :LOG "Step 3 FAILED - pulled file missing locally"
    pause
    exit /b
)

for %%Z in ("!flashimg!") do set FLASHSIZE=%%~zZ
if !FLASHSIZE! LSS 1000000 (
    echo.
    echo [!] Warning: pulled file is only !FLASHSIZE! bytes - that looks
    echo     too small to be a valid boot image.
    set /p sizeconfirm2="Continue anyway and proceed to flash? (Y/N): "
    if /i not "!sizeconfirm2!"=="Y" (
        echo [*] Aborted before flashing.
        call :LOG "Cancelled at Step 3 - suspicious file size"
        pause
        exit /b
    )
)

echo [+] pulled !NEWESTFILE! ^(!FLASHSIZE! bytes^)
set ST3=[OK] Step 3: Pulled !NEWESTFILE!
call :LOG "Step 3 done - pulled !NEWESTFILE! (!FLASHSIZE! bytes)"
timeout /t 2 >nul
goto STEP4

:STEP4
call :PRINTHEADER
echo   STEP 4: Flash + reboot
echo.
echo  Manager      : %MANAGER%
echo  File to flash: !NEWESTFILE!
echo  Target       : boot partition
echo.
echo [!] Bootloader must already be UNLOCKED. This will overwrite
echo     your boot partition automatically - no confirmation prompt.
timeout /t 3 >nul

echo.
echo [*] Re-checking that the device is still connected...
set STILLCONNECTED=
for /f "skip=1 tokens=1,2" %%A in ('adb devices') do (
    if "%%A"=="%FOUNDSERIAL%" if "%%B"=="device" set STILLCONNECTED=1
)
if not defined STILLCONNECTED (
    echo [!] Device %FOUNDSERIAL% is no longer connected/authorized.
    echo     Reconnect it and start over - nothing has been flashed.
    call :LOG "Aborted at Step 4 - device disconnected before bootloader reboot"
    pause
    exit /b
)
echo [+] Still connected.

echo [*] Rebooting to bootloader...
adb -s %FOUNDSERIAL% reboot bootloader
call :LOG "Step 4 - rebooting to bootloader"
echo [*] Waiting for device in fastboot mode... Press Q to cancel.
:WAITFB
fastboot devices | findstr . >nul
if errorlevel 1 (
    choice /c CQ /n /t 2 /d C >nul
    if errorlevel 2 (
        echo.
        echo [*] Cancelled by user. Device may still be in bootloader mode -
        echo     reboot it manually if needed.
        call :LOG "Cancelled at Step 4 (waiting for fastboot)"
        pause
        exit /b
    )
    goto WAITFB
)
echo [+] Device detected in fastboot.

echo [*] Waiting 5s for fastboot to stabilize...
timeout /t 5 >nul
set CURRENTSLOT=
for /f "tokens=2 delims=: " %%S in ('fastboot -s %FOUNDSERIAL% getvar current-slot 2^>^&1 ^| findstr /I "current-slot"') do set CURRENTSLOT=%%S
if defined CURRENTSLOT echo  Active slot  : !CURRENTSLOT! ^(A/B device - flash targets this slot automatically^)
echo.
echo  File to flash: !NEWESTFILE!
echo  Target       : boot partition
echo [!] Double-check this is really the correct boot.img for your device.
set /p confirm2="Type YES to confirm and flash now: "
if /i not "%confirm2%"=="YES" (
    echo [*] Cancelled. Boot partition NOT flashed.
    call :LOG "Cancelled at Step 4 (confirmation before flash)"
    pause
    exit /b
)

echo [*] Flashing boot partition...
timeout /t 5 >nul
fastboot -s %FOUNDSERIAL% flash boot "!flashimg!"
if %errorlevel% neq 0 (
    echo [!] Flash command reported an error. Check output above.
    call :LOG "Step 4 FAILED - flash error (exit code: %errorlevel%)"
    pause
    exit /b
)
echo [+] FLASHED SUCCESSFULLY.
set ST4=[OK] Step 4: Flashed
call :LOG "Step 4 done - flashed !flashimg!"
echo.
echo [*] Rebooting device ^(5s^)...
timeout /t 5 >nul
fastboot -s %FOUNDSERIAL% reboot
goto STEP5

:STEP5
call :PRINTHEADER
echo   STEP 5: Verifying root...
echo.
echo [*] Waiting for device to come back online (this can take a bit)...
adb wait-for-device

echo [*] Checking root access (approve any root prompt on your phone)...
echo.
set "VERIFYLOG=%WORKDIR%root_verify_%TSTAMP%.txt"
adb -s %FOUNDSERIAL% shell su -c id > "%VERIFYLOG%" 2>&1
type "%VERIFYLOG%"
echo.
findstr /c:"uid=0" "%VERIFYLOG%" >nul
if %errorlevel%==0 (
    echo [+] ROOT VERIFIED - uid=0 confirmed for %MANAGER%.
    set ST5=[OK] Step 5: Root verified
    call :LOG "Step 5 done - root verified for %MANAGER%"
) else (
    echo [!] Root NOT verified yet. Flash succeeded, but root isn't
    echo     showing active. Open %MANAGER% on the phone to check,
    echo     or make sure you approved the root prompt.
    set ST5=[!] Step 5: Root NOT confirmed - check manually
    call :LOG "Step 5 - root NOT confirmed"
)
echo.
goto DONE

:DONE
call :PRINTHEADER
echo   ALL STEPS FINISHED. Summary above.
echo.
call :LOG "Session finished"
echo Goodbye, boss!
pause
exit /b
