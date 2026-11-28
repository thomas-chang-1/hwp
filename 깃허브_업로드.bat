@echo off
chcp 949 <nul >nul
setlocal
cd /d "%~dp0"
for %%I in ("%CD%") do set "SLUG=%%~nxI"
title %SLUG% - GitHub 업로드
rem 더블클릭하면 이 앱 폴더를 GitHub 저장소 thomas-chang-1/hwp 에 올린다.
rem 업로드 기록은 숨김 폴더 .deploy-git 에 따로 둔다 (다른 저장소와 섞이지 않음).
rem 고친 버전도 이 폴더에 그대로 덮어써야 .deploy-git 이 남아 이어서 올라간다.
rem 저장소에 이미 웹으로 올린 파일이 있으면 그 기록을 이어받아 그 위에 올린다.
rem   깃허브_업로드.bat --check   : 올리지 않고 상태만 확인
set "REPO_URL=https://github.com/thomas-chang-1/hwp.git"
if /i "%~1"=="--check" set "CHECK=1"
set "GIT_DIR=%CD%\.deploy-git"
set "GIT_WORK_TREE=%CD%"

echo.
echo  ==============================================
echo    %SLUG% - GitHub 업로드
echo  ==============================================
echo.

where git >nul 2>nul
if errorlevel 1 goto no_git

rem 회사 자료 폴더가 앱 안에 있으면 중단
if exist "private\" goto private_here

if exist "%GIT_DIR%\HEAD" goto have_repo
if defined CHECK goto no_repo_check
git init -q -b main
if errorlevel 1 goto fail
attrib +h "%GIT_DIR%" >nul 2>nul
git config core.quotepath false
(echo .deploy-git/)>>"%GIT_DIR%\info\exclude"
:have_repo

git remote get-url origin >nul 2>nul
if not errorlevel 1 goto have_remote
if defined CHECK goto no_repo_check
git remote add origin "%REPO_URL%"
if errorlevel 1 goto fail

:have_remote
for /f "delims=" %%u in ('git remote get-url origin') do set "URL=%%u"
echo  저장소: %URL%

rem 아직 이 폴더에서 한 번도 올린 적이 없으면, 저장소에 이미 있는 기록을 먼저 이어받는다
git rev-parse -q --verify HEAD >nul 2>nul
if not errorlevel 1 goto status
if defined CHECK goto status
echo  저장소의 기존 기록을 가져오는 중... (처음이면 GitHub 로그인 창이 뜰 수 있어요)
git fetch -q origin main
if errorlevel 1 goto status
git reset -q origin/main
goto status

:no_repo_check
echo  저장소: 아직 연결 안 됨 - 처음 실행하면 %REPO_URL% 에 연결해 올립니다
echo  앱 폴더: %CD%
echo.
goto done_check

:status
set "CHANGED=0"
for /f %%c in ('git status --porcelain 2^>nul ^| find /c /v ""') do set "CHANGED=%%c"
echo  앱 폴더: %CD%
echo  아직 올리지 않은 변경: %CHANGED% 개
echo.
if defined CHECK goto done_check
if "%CHANGED%"=="0" goto push

git add -A
if errorlevel 1 goto fail
rem 엑셀·한글·PDF 같은 문서가 새로 들어가면 회사 자료인지 한 번 더 묻는다
set "DOCS=0"
for /f %%c in ('git diff --cached --name-only --diff-filter=A ^| findstr /i /l ".xls .csv .hwp .pdf .doc" ^| find /c /v ""') do set "DOCS=%%c"
if "%DOCS%"=="0" goto docs_ok
echo  [확인] 새로 올라갈 문서·엑셀 파일이 있습니다. 회사 자료가 아닌지 확인하세요.
git diff --cached --name-only --diff-filter=A | findstr /i /l ".xls .csv .hwp .pdf .doc"
choice /c YN /m " 그래도 올릴까요"
if not errorlevel 2 goto docs_ok
git reset -q
goto end
:docs_ok

git status --short
echo.
set "MSG="
set /p "MSG= 변경 메모를 적고 Enter (그냥 Enter = 오늘 날짜): "
if "%MSG%"=="" set "MSG=업데이트 %date% %time:~0,5%"
git commit -q -m "%MSG%"
if errorlevel 1 goto fail

:push
set "RETRIED="
:push_try
echo  올리는 중... 처음이면 GitHub 로그인 창이 뜹니다. 로그인해 주세요.
git push -u origin main
if not errorlevel 1 goto pushed
if defined RETRIED goto push_fail
rem GitHub 웹에서 따로 올린 파일이 있으면 받아서 합친 뒤 한 번 더 올린다
set "RETRIED=1"
echo.
echo  저장소에 새 내용이 있어 먼저 받아서 합칩니다...
git pull -q --rebase origin main
if errorlevel 1 goto pull_fail
goto push_try

:pushed
echo.
echo  [완료] GitHub 에 올렸습니다: https://github.com/thomas-chang-1/hwp
echo   Vercel 이나 GitHub Pages 에 이 저장소를 한 번 연결해 두면
echo   다음부터는 올릴 때마다 1~2분 뒤 자동으로 배포됩니다.
echo   sw.js 첫 줄의 버전 숫자를 올렸는지도 확인하세요 (안 올리면 설치한 앱이 예전 화면).
goto end

:pull_fail
git rebase --abort >nul 2>nul
echo.
echo  [실패] 저장소의 내용과 이 폴더의 내용이 같은 곳에서 서로 다르게 바뀌어 자동으로 합치지 못했습니다.
echo   이 창 내용을 Claude 에게 보여 주세요.
goto end

:push_fail
echo.
echo  [실패] 위 메시지를 확인하세요.
echo   - 로그인 창을 닫았다면 다시 실행해 로그인하세요.
echo   - thomas-chang-1 계정으로 로그인했는지 확인하세요 (이 저장소에 쓸 권한이 있어야 합니다).
echo   - 앱을 새 폴더로 옮겨 기록이 끊겼다면, 예전 앱 폴더에 덮어쓰고 다시 실행하세요.
goto end

:no_git
echo  [오류] Git 이 설치되어 있지 않습니다. 열리는 페이지에서 설치한 뒤 다시 실행하세요.
start "" "https://git-scm.com/download/win"
goto end

:private_here
echo  [중단] 앱 폴더 안에 private 폴더가 있습니다. 회사 자료는 앱 폴더 밖으로 옮긴 뒤 다시 실행하세요.
goto end

:fail
echo.
echo  [실패] 위 메시지를 확인하세요.
echo   - Please tell me who you are 가 보이면 git 사용자 이름·이메일을 먼저 설정해야 합니다.
goto end

:done_check
echo  확인만 했습니다. 실제로 올리려면 --check 없이 실행하세요.
exit /b 0

:end
echo.
pause
