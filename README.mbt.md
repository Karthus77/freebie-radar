# 白嫖雷达 Freebie Radar

把散落在各处的免费额度、试用服务器、竞赛截止日，变成一张按紧急程度排序的「别浪费」清单。

一款用 MoonBit 编写的本地 CLI 工具：录入到期日与额度后，自动计算剩余天数、按紧急程度分级，并生成 Markdown / JSON 提醒报告。附带一条命令的仓库验收自检。

## 为什么做它

作者本人就是目标用户：OpenAI API 赠送额度 $94 将在 2027-01-28 过期，腾讯云东京服务器将在 2027-02-06 到期且自动续费已关，MoonBit 12 月赛的截止日又只写「以官方通知为准」。这个工具就是为了不再让免费的东西悄悄过期。

## 快速开始

```bash
# 构建
moon build

# 用示例数据生成报告（参考日期 2026-12-30）
moon run cmd/main -- report --input examples/assets.json --today 2026-12-30

# 把报告写到文件
moon run cmd/main -- report --input examples/assets.json --today 2026-12-30 \
  --out-md examples/report.md --out-json examples/report.json

# 验收自检：检查仓库是否具备 README、许可证、示例与测试
moon run cmd/main -- selfcheck
```

## 资产文件格式

本地 JSON 文件，可以是裸数组，也可以是带 `assets` 键的对象：

```json
{
  "assets": [
    {
      "name": "OpenAI API 赠送额度",
      "kind": "API 额度",
      "due": "2027-01-28",
      "amount": "$94.00",
      "note": "ChatGPT Pro 赠送额度，不用就清零",
      "remind_days": 7
    },
    {
      "name": "MoonBit 12 月赛",
      "kind": "竞赛",
      "due": null,
      "amount": "300 Token + 500 元现金",
      "note": "报名/验收截止以官方通知为准",
      "remind_days": 7
    }
  ]
}
```

- `name` / `kind`：必填。
- `due`：到期日 `YYYY-MM-DD`，或 `null`（截止日未公布）。
- `amount` / `note`：可选，默认空字符串。
- `remind_days`：可选，默认 7。

## 紧急程度

| 剩余天数 | 分级 |
| --- | --- |
| 已过期（< 0） | 已过期 |
| 0–7 天 | 7 天内 |
| 8–30 天 | 30 天内 |
| 31 天以上 | 安全 |
| 未公布截止日 | 未知 |

报告按紧急程度排序，同级按到期日排序；「本周要处理」列出已过期与 7 天内的资产。

## 开发

```bash
moon fmt     # 格式化
moon check   # 类型检查
moon test    # 运行单元测试
moon test --update  # 刷新报告快照
```

测试覆盖：闰年与跨年日期边界、已过期日期、分级阈值、排序、JSON 解析、Markdown/JSON 报告快照、自检缺失项。

## 明确不做

- 不抓取任何平台数据，不自动登录任何云厂商。
- 不自动续费、不发推送、不调用任何付费 API。
- 工具只读本地文件、只写你指定的报告文件。

## 许可证

MIT，见 [LICENSE](LICENSE)。
