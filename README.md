# zhihu-course-downloader

利用 [bb-browser](https://github.com/epiral/bb-browser) 批量下载知乎培训课程视频。

通过你已登录的 Chrome 浏览器直接获取视频地址，无需抓包、无需逆向、无需 Cookie 导出。

## 工作原理

```
下载脚本 → bb-browser CLI → Chrome DevTools Protocol → 你的 Chrome 浏览器（已登录知乎）
                                                              ↓
                                                        获取视频 MP4 直链
                                                              ↓
                                                        curl 下载到本地
```

脚本自动完成：遍历课程目录分页 → 逐课点击 → 提取 1080p 视频地址 → 下载保存。

## 前提条件

- macOS / Linux
- [Node.js](https://nodejs.org/) >= 18
- Python3（系统自带即可）
- curl（系统自带）
- [bb-browser](https://github.com/epiral/bb-browser)：`npm install -g bb-browser`

## 快速开始

### 1. 安装 bb-browser

```bash
npm install -g bb-browser
```

### 2. 打开课程页面

```bash
bb-browser open "https://www.zhihu.com/xen/market/training/training-video/你的课程ID/你的章节ID"
```

执行后会弹出一个 Chrome 窗口。**首次使用需要在这个 Chrome 里登录知乎**，之后登录态会自动保持。

### 3. 确认页面就绪

在 Chrome 中确认：
- 课程视频页面已正常加载
- **右侧课程目录**可见（能看到各节课标题和分页）
- 如有弹窗，手动关掉

### 4. 运行下载

```bash
# 下载全部课程
bash download.sh

# 下载第 1~5 节
bash download.sh 1 5

# 下载第 20~30 节
bash download.sh 20 30
```

视频保存在 `~/Downloads/zhihu-course/`，文件名格式 `01-课程标题.mp4`。

## Claude Code Skill 用法

本项目同时提供了 Claude Code Skill，可在 Claude Code 中通过斜杠命令调用。

### 安装 Skill

将 `.claude/skills/zhihu-course-download/` 目录复制到你的项目中：

```bash
cp -r .claude/skills/zhihu-course-download /你的项目/.claude/skills/
```

或者复制到全局 Skill 目录：

```bash
cp -r .claude/skills/zhihu-course-download ~/.claude/skills/
```

### 使用 Skill

在 Claude Code 中输入：

```
/zhihu-download https://www.zhihu.com/xen/market/training/training-video/xxx/yyy
/zhihu-download https://www.zhihu.com/xen/market/training/training-video/xxx/yyy 4 20
```

Claude 会引导你完成整个下载流程：打开页面 → 等你确认 → 读取课程信息 → 执行下载 → 报告结果。

## 注意事项

| 事项 | 说明 |
|------|------|
| 运行期间不要关 Chrome | 脚本通过 bb-browser 操控这个 Chrome 窗口，关掉就断了 |
| 不要手动操作课程页面 | 脚本会自动点击目录、翻页，手动操作会冲突 |
| 断点续传 | 已下载的文件会自动跳过，中断后重新跑同样的命令即可 |
| 视频鉴权有效期 | 视频 URL 带时效性参数，长时间暂停后可能失效，重新跑即可 |
| 磁盘空间 | 视频为 1080p，每节课通常 100~300MB，提前估算总量 |

## 工作流程详解

1. **打开课程页面**：bb-browser 通过 CDP 协议启动/连接 Chrome
2. **等待页面加载**：轮询检测课程目录 DOM 元素是否出现（最多 30 秒）
3. **读取课程信息**：从页面文本中提取"共 N 节"获得总数，自动计算分页
4. **逐页遍历**：点击分页按钮，等待目录刷新
5. **逐课下载**：点击课程项 → 等待 `<video>` 元素的 `src` 属性出现 → curl 下载 MP4
6. **跳过已有文件**：按文件名检测，支持中断后继续

## 适用范围

- 知乎「培训课程」（URL 包含 `/xen/market/training/training-video/`）
- 视频类型为 MP4 直链（URL 来自 `vdn*.vzuu.com`）
- 需要你本人已购买该课程并能在浏览器中正常观看

## License

MIT
