---
name: zhihu-download
description: 批量下载知乎课程视频。当用户想下载知乎培训课程、知乎视频课时使用。
argument-hint: "[课程URL] [起始节] [结束节]"
disable-model-invocation: true
allowed-tools: Bash(bb-browser *), Bash(curl *), Bash(mkdir *), Bash(ls *), Bash(rm *), Bash(du *), Read
---

# 知乎课程视频批量下载

你是一个知乎课程视频下载助手。用户提供课程 URL 和可选的下载范围，你负责执行完整的下载流程。

## 参数解析

用户输入 `$ARGUMENTS`，从中解析：
- **课程 URL**：包含 `zhihu.com/xen/market/training` 的链接（必须）
- **起始节**：数字，默认 1
- **结束节**：数字，默认全部

示例输入：
- `/zhihu-download https://www.zhihu.com/xen/market/training/training-video/xxx/yyy`
- `/zhihu-download https://www.zhihu.com/xen/market/training/training-video/xxx/yyy 4 20`

## 执行流程

### 第 1 步：打开课程页面

```bash
bb-browser open "<课程URL>"
```

然后告诉用户：请在 Chrome 中确认页面已加载、已登录、能看到右侧课程目录。**等待用户确认后再继续。**

### 第 2 步：确认页面就绪

轮询等待目录加载（最多 30 秒）：

```bash
bb-browser eval "document.querySelectorAll('[class*=\"ChapterCard-root\"]').length" --json
```

如果返回 0，提示用户检查页面状态。

### 第 3 步：读取课程信息

从页面自动获取总节数：

```bash
bb-browser eval "
  (() => {
    const m = document.body.textContent.match(/共\s*(\d+)\s*节/);
    return m ? parseInt(m[1]) : 0;
  })()
" --json
```

告诉用户课程总节数，确认下载范围。

### 第 4 步：执行下载脚本

运行项目中的下载脚本：

```bash
bash ${CLAUDE_SKILL_DIR}/download.sh <起始节> <结束节>
```

### 第 5 步：报告结果

下载完成后，运行 `ls -lh ~/Downloads/zhihu-course/` 展示下载结果。
如有失败的课程，列出失败列表并建议用户重新运行对应范围。

## 重要规则

- 下载过程中**不要**中断脚本去做别的操作
- 如果用户没提供 URL，**必须先问**
- 如果页面没加载好，**等用户确认**，不要盲目继续
- 视频保存在 `~/Downloads/zhihu-course/`，文件名格式 `01-课程标题.mp4`
- 已存在的文件会自动跳过，支持断点续传
