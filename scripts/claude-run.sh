#!/bin/bash
# 프로젝트 루트의 _prompt.md 파일을 읽어서 Claude Code에 전달
# 사용법: cr (alias) 또는 claude-run

PROMPT_FILE="_prompt.md"

if [ ! -f "$PROMPT_FILE" ]; then
  echo "❌ ${PROMPT_FILE} 파일이 없습니다. 현재 디렉토리: $(pwd)"
  exit 1
fi

CONTENT=$(cat "$PROMPT_FILE")

if [ -z "$CONTENT" ]; then
  echo "❌ ${PROMPT_FILE} 파일이 비어있습니다."
  exit 1
fi

echo "📋 프롬프트 실행: $(head -1 "$PROMPT_FILE")"
echo "---"

# --continue: 이전 세션 이어서 실행
claude --continue --print "$CONTENT"
