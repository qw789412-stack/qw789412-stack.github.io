@echo off
chcp 65001 >nul
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || goto :file_error

rem ===== 只需要修改下方 GitHub 帳號一次 =====
set "GITHUB_USER=qw789412-stack"
rem ==========================================

if "%GITHUB_USER%"=="YOUR_GITHUB_USERNAME" goto :username_error
if not defined GITHUB_USER goto :username_error
set "REPO_URL=https://github.com/%GITHUB_USER%/%GITHUB_USER%.github.io.git"

where git >nul 2>&1
if errorlevel 1 goto :git_missing
if not exist "index.html" goto :missing_index

echo.
echo [1/4] 檢查 Git 儲存庫及遠端設定...
if exist ".git" goto :check_branch
git init
if errorlevel 1 goto :git_error
git branch -M main
if errorlevel 1 goto :git_error

:check_branch
set "CURRENT_BRANCH="
for /f "delims=" %%B in ('git symbolic-ref --short HEAD') do set "CURRENT_BRANCH=%%B"
if not "%CURRENT_BRANCH%"=="main" goto :branch_error

set "CURRENT_REMOTE="
for /f "delims=" %%R in ('git remote get-url origin 2^>nul') do set "CURRENT_REMOTE=%%R"
if not defined CURRENT_REMOTE goto :add_remote
if /i not "%CURRENT_REMOTE%"=="%REPO_URL%" goto :remote_error
goto :workflow

:add_remote
git remote add origin "%REPO_URL%"
if errorlevel 1 goto :git_error

:workflow
echo.
echo [2/4] 檢查 GitHub Pages 部署設定...
if exist ".github\workflows\deploy.yml" goto :stage
if exist ".github\workflows" goto :write_workflow
mkdir ".github\workflows"
if errorlevel 1 goto :file_error

:write_workflow
call :create_workflow
if errorlevel 1 goto :file_error
if not exist ".github\workflows\deploy.yml" goto :file_error
echo 已建立 .github\workflows\deploy.yml

:stage
echo.
echo [3/4] 儲存本次履歷修改...
git add .
if errorlevel 1 goto :git_error
git diff --cached --quiet
if errorlevel 2 goto :git_error
if not errorlevel 1 goto :no_changes
git commit -m "自動更新個人履歷"
if errorlevel 1 goto :commit_error
goto :push

:no_changes
echo 沒有新修改，跳過 commit，仍會嘗試推送。

:push
echo.
echo [4/4] 上傳至 GitHub...
git push -u origin main
if errorlevel 1 goto :push_error

echo.
echo [成功] 已完成 Git 推送。部署結果請查看 GitHub Actions。
echo Actions: https://github.com/%GITHUB_USER%/%GITHUB_USER%.github.io/actions
echo 網站: https://%GITHUB_USER%.github.io/
echo 若尚未啟用 Pages，請在 Settings - Pages - Source 選 GitHub Actions。
echo 若首次部署失敗，設定後可到 Actions 手動 Run workflow。
pause
exit /b 0

:username_error
echo [錯誤] 請用記事本編輯批次檔，將 GITHUB_USER 改成你的 GitHub 使用者名稱。
goto :fail

:git_missing
echo [錯誤] 找不到 Git。請確認 Git for Windows 已安裝並加入 PATH。
goto :fail

:missing_index
echo [錯誤] 找不到 index.html，請把履歷網頁放在本批次檔旁邊。
goto :fail

:branch_error
echo [錯誤] 目前不是 main 分支。請確認專案分支後再執行。
goto :fail

:remote_error
echo [錯誤] 現有 origin 與設定的 GitHub 網址不同，已停止以免上傳錯誤專案。
echo 目前 origin: "%CURRENT_REMOTE%"
echo 預期 origin: "%REPO_URL%"
echo 請確認帳號與儲存庫，勿任意變更其他專案的 origin。
goto :fail

:file_error
echo [錯誤] 無法進入資料夾或建立部署設定檔，請檢查資料夾寫入權限。
goto :fail

:git_error
echo [錯誤] Git 指令執行失敗，請查看上方原始錯誤訊息。
goto :fail

:commit_error
echo [錯誤] 提交失敗，請查看上方 Git 錯誤訊息。
echo 若提示 Author identity unknown，請在 Git Bash 執行：
echo git config --global user.name "你的姓名"
echo git config --global user.email "你的 GitHub 電子郵件"
goto :fail

:push_error
echo.
echo [錯誤] git push 失敗。上方是 Git 顯示的實際錯誤原因。
echo 1. Authentication failed 或 Permission denied：完成 GitHub 瀏覽器登入並確認帳號權限。
echo 2. Repository not found：確認帳號正確，且已建立同名 github.io 儲存庫。
echo 3. non-fast-forward 或 fetch first：遠端已有提交，請先確認並整合遠端內容。
echo    本程式不會強制推送，以免覆蓋 GitHub 上現有檔案。
echo 4. Workflow permission：若憑證被拒絕更新 workflow，請重新授權具備 workflow 寫入權限的登入方式。
echo 5. 網路或連線錯誤：確認可以連線 github.com，再執行一次。
echo 遠端位置："%REPO_URL%"
goto :fail

:fail
echo.
pause
exit /b 1

:create_workflow
(
    echo(name: Deploy Resume to GitHub Pages
    echo(
    echo(on:
    echo(  push:
    echo(    branches: [main]
    echo(  workflow_dispatch:
    echo(
    echo(permissions:
    echo(  contents: read
    echo(  pages: write
    echo(  id-token: write
    echo(
    echo(concurrency:
    echo(  group: pages
    echo(  cancel-in-progress: false
    echo(
    echo(jobs:
    echo(  deploy:
    echo(    runs-on: ubuntu-latest
    echo(    environment:
    echo(      name: github-pages
    echo(      url: ${{ steps.deployment.outputs.page_url }}
    echo(    steps:
    echo(      - name: Checkout
    echo(        uses: actions/checkout@v6
    echo(      - name: Configure Pages
    echo(        uses: actions/configure-pages@v5
    echo(      - name: Prepare site
    echo(        run: ^|
    echo(          mkdir -p _site
    echo(          cp index.html _site/
    echo(          if [ -f avatar.jpg ]; then cp avatar.jpg _site/; fi
    echo(          if [ -f favicon.png ]; then cp favicon.png _site/; fi
    echo(      - name: Upload Pages artifact
    echo(        uses: actions/upload-pages-artifact@v4
    echo(        with:
    echo(          path: _site
    echo(      - name: Deploy Pages
    echo(        id: deployment
    echo(        uses: actions/deploy-pages@v4
) > ".github\workflows\deploy.yml"
exit /b %errorlevel%
