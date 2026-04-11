# project-prompt.zsh
# VSCode 터미널에서 PROJECT_NAME 환경변수 기반으로 프롬프트에 프로젝트명+색상 표시
#
# 사용법: source ~/.zshrc 에서 자동 로드됨
# VSCode 각 프로젝트 폴더의 .vscode/settings.json에서 PROJECT_NAME, PROJECT_COLOR 설정

_project_prompt() {
  if [[ -n "$PROJECT_NAME" && -n "$PROJECT_COLOR" ]]; then
    echo "%F{$PROJECT_COLOR}[$PROJECT_NAME]%f "
  elif [[ -n "$PROJECT_NAME" ]]; then
    echo "%F{cyan}[$PROJECT_NAME]%f "
  fi
}

# 기존 프롬프트 앞에 프로젝트 태그 추가
setopt PROMPT_SUBST
PROMPT='$(_project_prompt)%F{green}%~%f %# '
