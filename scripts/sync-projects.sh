#!/bin/bash
# active.code-workspace의 폴더 목록 기준으로 project-manager를 동기화
# - projects/ 심볼릭 링크
# - _docs → OneDrive 심볼릭
# - _shared → OneDrive 심볼릭
# - .vscode/settings.json (PROJECT_NAME 환경변수)
# - _docs/prompts 디렉토리
#
# 사용법: sync-projects

# --- 환경 자동 감지 ---
detect_env() {
    case "$(uname -s)" in
        Darwin)
            PLATFORM="mac"
            # OneDrive 경로 자동 탐색
            ONEDRIVE=$(find ~/Library/CloudStorage -maxdepth 1 -name "OneDrive*" -type d 2>/dev/null | head -1)
            if [ -z "$ONEDRIVE" ]; then
                echo "OneDrive 폴더를 찾을 수 없습니다."
                exit 1
            fi
            ONEDRIVE="$ONEDRIVE/workspace"
            ;;
        Linux)
            PLATFORM="linux"
            # WSL 또는 Linux의 OneDrive 경로
            if [ -d "/mnt/c/Users" ]; then
                # WSL
                WIN_USER=$(cmd.exe /c "echo %USERNAME%" 2>/dev/null | tr -d '\r')
                ONEDRIVE="/mnt/c/Users/$WIN_USER/OneDrive/workspace"
            else
                ONEDRIVE="$HOME/OneDrive/workspace"
            fi
            ;;
        MINGW*|MSYS*|CYGWIN*)
            PLATFORM="windows"
            ONEDRIVE="$USERPROFILE/OneDrive/workspace"
            ;;
        *)
            echo "지원하지 않는 OS: $(uname -s)"
            exit 1
            ;;
    esac

    # 프로젝트 루트 (이 스크립트 기준으로 탐색)
    SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
    PM_DIR="$(dirname "$SCRIPT_DIR")"
    BASE="$(dirname "$PM_DIR")"
    WORKSPACE="$BASE/active.code-workspace"
    PROJECTS_DIR="$PM_DIR/projects"
}

detect_env

echo "=== 환경 ==="
echo "OS: $PLATFORM"
echo "OneDrive: $ONEDRIVE"
echo "프로젝트 루트: $BASE"
echo ""

if [ ! -f "$WORKSPACE" ]; then
    echo "workspace 파일을 찾을 수 없습니다: $WORKSPACE"
    exit 1
fi

# workspace 파일에서 폴더 이름 추출
folder_names=$(python3 -c "
import json, os
with open('$WORKSPACE') as f:
    data = json.load(f)
for folder in data['folders']:
    name = folder.get('name') or os.path.basename(folder['path'])
    print(name)
")

mkdir -p "$PROJECTS_DIR"

added=0

for name in $folder_names; do
    proj_dir="$BASE/$name"

    # 1. projects/ 심볼릭 링크 (중앙 조망)
    link="$PROJECTS_DIR/$name"
    if [ ! -L "$link" ]; then
        if [ "$name" = "project-manager" ]; then
            ln -sfn "../_docs" "$link"
        else
            ln -sfn "../../$name/_docs" "$link"
        fi
        echo "LINKED: projects/$name"
        added=$((added+1))
    fi

    # 2. _docs → OneDrive 심볼릭
    docs_path="$proj_dir/_docs"
    if [ ! -e "$docs_path" ] && [ "$name" != "project-manager" ]; then
        onedrive_path="$ONEDRIVE/projects/$name"
        mkdir -p "$onedrive_path"/{specs,runbook,worklogs}
        ln -s "$onedrive_path" "$docs_path"
        echo "DOCS LINKED: $name/_docs"
    fi

    # 3. _shared → OneDrive 심볼릭
    shared_path="$proj_dir/_shared"
    if [ ! -e "$shared_path" ]; then
        mkdir -p "$ONEDRIVE/_shared"
        ln -s "$ONEDRIVE/_shared" "$shared_path"
        echo "SHARED LINKED: $name/_shared"
    fi

    # 4. prompts 디렉토리
    real_docs=$(realpath "$docs_path" 2>/dev/null)
    if [ -n "$real_docs" ] && [ ! -d "$real_docs/prompts/agents" ]; then
        mkdir -p "$real_docs/prompts/agents" "$real_docs/prompts/archive"
        touch "$real_docs/prompts/agents/.gitkeep" "$real_docs/prompts/archive/.gitkeep"
        echo "PROMPTS CREATED: $name"
    fi

    # 5. .vscode/settings.json (PROJECT_NAME)
    vscode_dir="$proj_dir/.vscode"
    settings_file="$vscode_dir/settings.json"
    if [ -d "$proj_dir" ] && [ ! -f "$settings_file" ]; then
        mkdir -p "$vscode_dir"
        cat > "$settings_file" <<EOJSON
{
  "terminal.integrated.env.osx": {
    "PROJECT_NAME": "$name"
  },
  "terminal.integrated.env.linux": {
    "PROJECT_NAME": "$name"
  }
}
EOJSON
        echo "VSCODE SETTINGS: $name"
    fi
done

# 삭제된 프로젝트 정리
for link in "$PROJECTS_DIR"/*; do
    name=$(basename "$link")
    if ! echo "$folder_names" | grep -qx "$name"; then
        rm "$link"
        echo "REMOVED: projects/$name"
    fi
done

echo ""
echo "동기화 완료 (추가: $added)"
