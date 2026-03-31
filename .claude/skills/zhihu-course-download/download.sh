#!/bin/bash
# 知乎课程批量下载脚本
# 用法：
#   bash download-zhihu-course.sh           # 下载全部课程
#   bash download-zhihu-course.sh 1 5       # 下载第 1~5 节
#   bash download-zhihu-course.sh 20 30     # 下载第 20~30 节
# 前提：
#   1. 已安装 bb-browser：npm install -g bb-browser
#   2. 在 Chrome 中打开知乎课程页面并登录
#   3. 页面右侧能看到课程目录

OUTPUT_DIR="$HOME/Downloads/zhihu-course"
mkdir -p "$OUTPUT_DIR"

PER_PAGE=10
LESSON_NUM=0

# 等待目录加载，最多等 30 秒
wait_for_catalog() {
  for attempt in $(seq 1 15); do
    COUNT=$(bb-browser eval "document.querySelectorAll('[class*=\"ChapterCard-root\"]').length" --json 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['data']['result'])" 2>/dev/null)
    if [ "$COUNT" -gt 0 ] 2>/dev/null; then
      echo "$COUNT"
      return 0
    fi
    sleep 2
  done
  echo "0"
  return 1
}

# 等待视频 src 出现，最多等 15 秒
wait_for_video() {
  for attempt in $(seq 1 5); do
    URL=$(bb-browser eval "document.querySelector('video')?.src || ''" --json 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['data']['result'])" 2>/dev/null)
    if [ -n "$URL" ] && [ "$URL" != "" ] && [ "$URL" != "null" ]; then
      echo "$URL"
      return 0
    fi
    sleep 3
  done
  echo ""
  return 1
}

# ── 等待目录加载 ──
echo "等待课程目录加载..."
INIT_COUNT=$(wait_for_catalog)
if [ "$INIT_COUNT" = "0" ]; then
  echo "✗ 课程目录未加载，请确认："
  echo "  1. bb-browser 的 Chrome 窗口中已打开知乎课程页面"
  echo "  2. 已登录知乎"
  echo "  3. 页面右侧能看到课程目录"
  exit 1
fi

# ── 自动读取总节数和分页数 ──
TOTAL=$(bb-browser eval "
  (() => {
    const m = document.body.textContent.match(/共\s*(\d+)\s*节/);
    return m ? parseInt(m[1]) : 0;
  })()
" --json 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['data']['result'])")

if [ "$TOTAL" -eq 0 ] 2>/dev/null; then
  echo "✗ 无法读取课程总节数，请确认课程目录已显示"
  exit 1
fi

TOTAL_PAGES=$(( (TOTAL + PER_PAGE - 1) / PER_PAGE ))

START=${1:-1}
END=${2:-$TOTAL}

# 参数校验
if [ "$END" -gt "$TOTAL" ]; then
  END=$TOTAL
fi
if [ "$START" -lt 1 ] || [ "$START" -gt "$END" ]; then
  echo "✗ 参数错误：起始($START)必须 >= 1 且 <= 结束($END)"
  exit 1
fi

echo "课程共 $TOTAL 节（$TOTAL_PAGES 页），本次下载第 $START ~ $END 节"
echo "输出到 $OUTPUT_DIR"
echo ""

for page in $(seq 1 $TOTAL_PAGES); do
  PAGE_START=$(( (page - 1) * PER_PAGE + 1 ))
  PAGE_END=$(( page * PER_PAGE ))

  if [ "$PAGE_START" -gt "$END" ]; then
    break
  fi
  if [ "$PAGE_END" -lt "$START" ]; then
    LESSON_NUM=$PAGE_END
    continue
  fi

  echo "=== 翻到第 $page 页 ==="

  if [ "$page" -gt 1 ]; then
    bb-browser eval "
      (() => {
        const allDivs = document.querySelectorAll('div');
        for (const d of allDivs) {
          if (d.textContent.trim() === '$page' && d.children.length === 0 && d.offsetParent !== null) {
            const parent = d.parentElement;
            const siblings = [...parent.children].map(c => c.textContent.trim());
            if (siblings.includes('上一页') && siblings.includes('下一页')) {
              d.click();
              return 'clicked';
            }
          }
        }
        return 'not found';
      })()
    " 2>/dev/null
    sleep 2
    wait_for_catalog > /dev/null
  fi

  ITEMS=$(bb-browser eval "document.querySelectorAll('[class*=\"ChapterCard-root\"]').length" --json 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['data']['result'])")

  echo "  本页 $ITEMS 节课"

  for i in $(seq 0 $(($ITEMS - 1))); do
    LESSON_NUM=$((LESSON_NUM + 1))

    if [ "$LESSON_NUM" -lt "$START" ] || [ "$LESSON_NUM" -gt "$END" ]; then
      continue
    fi

    TITLE=$(bb-browser eval "
      document.querySelectorAll('[class*=\"ChapterCard-root\"]')[$i]?.textContent?.trim()?.replace(/直播课 · 回放/, '')?.trim() || 'unknown'
    " --json 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['data']['result'])")

    echo "[$LESSON_NUM/$END] $TITLE"

    bb-browser eval "document.querySelectorAll('[class*=\"ChapterCard-root\"]')[$i]?.click()" 2>/dev/null

    VIDEO_URL=$(wait_for_video)

    if [ -z "$VIDEO_URL" ]; then
      echo "  ✗ 未找到视频 URL，跳过"
      continue
    fi

    SAFE_TITLE=$(echo "$TITLE" | tr '/:*?"<>|\\' '_' | tr ' ' '_')
    FILENAME=$(printf "%02d-%s.mp4" "$LESSON_NUM" "$SAFE_TITLE")

    if [ -f "$OUTPUT_DIR/$FILENAME" ]; then
      echo "  - 已存在，跳过"
      continue
    fi

    echo "  ↓ 下载中..."
    curl -L -s -o "$OUTPUT_DIR/$FILENAME" "$VIDEO_URL"

    if [ $? -eq 0 ] && [ -s "$OUTPUT_DIR/$FILENAME" ]; then
      SIZE=$(du -h "$OUTPUT_DIR/$FILENAME" | cut -f1)
      echo "  ✓ 已保存: $FILENAME ($SIZE)"
    else
      echo "  ✗ 下载失败"
      rm -f "$OUTPUT_DIR/$FILENAME"
    fi

    sleep 1
  done
done

echo ""
echo "完成！文件在: $OUTPUT_DIR"
ls -lh "$OUTPUT_DIR"
