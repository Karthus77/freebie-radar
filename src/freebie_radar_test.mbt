///|
/// Blackbox tests for the Freebie Radar library.
/// Run with `moon test`; refresh snapshots with `moon test --update`.

///|
test "leap year and month lengths" {
  assert_true(@freebie-radar.is_leap_year(2024))
  assert_true(@freebie-radar.is_leap_year(2000))
  assert_false(@freebie-radar.is_leap_year(2023))
  assert_false(@freebie-radar.is_leap_year(1900))
  assert_eq(@freebie-radar.days_in_month(2024, 2), 29)
  assert_eq(@freebie-radar.days_in_month(2023, 2), 28)
  assert_eq(@freebie-radar.days_in_month(2027, 1), 31)
  assert_eq(@freebie-radar.days_in_month(2027, 4), 30)
}

///|
test "date parsing rejects impossible dates" {
  assert_true(@freebie-radar.parse_date("2024-02-29") is Some(_))
  assert_true(@freebie-radar.parse_date("2023-02-29") is None)
  assert_true(@freebie-radar.parse_date("2027-02-30") is None)
  assert_true(@freebie-radar.parse_date("2027-13-01") is None)
  assert_true(@freebie-radar.parse_date("not-a-date") is None)
}

///|
test "days between dates across year boundaries" {
  let dec30 = @freebie-radar.parse_date("2026-12-30").unwrap()
  let jan28 = @freebie-radar.parse_date("2027-01-28").unwrap()
  let feb06 = @freebie-radar.parse_date("2027-02-06").unwrap()
  // The two real demo assets: 29 and 38 days from 2026-12-30.
  assert_eq(@freebie-radar.days_between(dec30, jan28), 29)
  assert_eq(@freebie-radar.days_between(dec30, feb06), 38)
  assert_eq(@freebie-radar.days_between(jan28, dec30), -29)
  // Leap day: 2024-02-28 to 2024-03-01 spans two days.
  let feb28 = @freebie-radar.parse_date("2024-02-28").unwrap()
  let mar01 = @freebie-radar.parse_date("2024-03-01").unwrap()
  assert_eq(@freebie-radar.days_between(feb28, mar01), 2)
  // Non-leap year: one day.
  let feb28_2023 = @freebie-radar.parse_date("2023-02-28").unwrap()
  let mar01_2023 = @freebie-radar.parse_date("2023-03-01").unwrap()
  assert_eq(@freebie-radar.days_between(feb28_2023, mar01_2023), 1)
}

///|
test "urgency thresholds" {
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(Some(-1))),
    "已过期",
  )
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(Some(0))),
    "7 天内",
  )
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(Some(7))),
    "7 天内",
  )
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(Some(8))),
    "30 天内",
  )
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(Some(30))),
    "30 天内",
  )
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(Some(31))),
    "安全",
  )
  assert_eq(
    @freebie-radar.urgency_label(@freebie-radar.urgency_of(None)),
    "未知",
  )
}

///|
test "sorting puts urgent assets first" {
  let today = @freebie-radar.parse_date("2026-12-30").unwrap()
  let assets : Array[@freebie-radar.Asset] = [
    {
      name: "安全的",
      kind: "服务器",
      due: @freebie-radar.parse_date("2027-03-01"),
      amount: "",
      note: "",
      remind_days: 7,
    },
    {
      name: "过期的",
      kind: "额度",
      due: @freebie-radar.parse_date("2026-12-01"),
      amount: "",
      note: "",
      remind_days: 7,
    },
    {
      name: "未知的",
      kind: "竞赛",
      due: None,
      amount: "",
      note: "",
      remind_days: 7,
    },
    {
      name: "紧急的",
      kind: "额度",
      due: @freebie-radar.parse_date("2027-01-02"),
      amount: "",
      note: "",
      remind_days: 7,
    },
  ]
  let sorted = @freebie-radar.sort_assets(assets, today)
  assert_eq(sorted[0].name, "过期的")
  assert_eq(sorted[1].name, "紧急的")
  assert_eq(sorted[2].name, "安全的")
  assert_eq(sorted[3].name, "未知的")
}

///|
test "parse example assets json" {
  let text =
    #|{
    #|  "assets": [
    #|    {"name": "OpenAI API 赠送额度", "kind": "API 额度", "due": "2027-01-28", "amount": "$94.00", "note": "不用就清零", "remind_days": 7},
    #|    {"name": "MoonBit 12 月赛", "kind": "竞赛", "due": null, "amount": "300 Token + 500 元现金", "note": "截止以官方通知为准", "remind_days": 7}
    #|  ]
    #|}
  let assets = @freebie-radar.parse_assets(text)
  assert_eq(assets.length(), 2)
  assert_eq(assets[0].name, "OpenAI API 赠送额度")
  assert_true(assets[0].due is Some(_))
  assert_true(assets[1].due is None)
  let today = @freebie-radar.parse_date("2026-12-30").unwrap()
  assert_eq(@freebie-radar.days_remaining(assets[0], today), Some(29))
}

///|
test "markdown report snapshot" {
  let today = @freebie-radar.parse_date("2026-12-30").unwrap()
  let assets = @freebie-radar.parse_assets(
    "{\"assets\": [{\"name\": \"OpenAI API 赠送额度\", \"kind\": \"API 额度\", \"due\": \"2027-01-28\", \"amount\": \"$94.00\", \"note\": \"不用就清零\", \"remind_days\": 7}, {\"name\": \"腾讯云东京轻量服务器\", \"kind\": \"云服务器\", \"due\": \"2027-02-06\", \"amount\": \"无限流量\", \"note\": \"自动续费已关\", \"remind_days\": 14}]}",
  )
  let report = @freebie-radar.build_report(assets, today)
  inspect(
    @freebie-radar.render_markdown(report),
    content=(
      #|# 白嫖雷达 Freebie Radar
      #|
      #|参考日期：2026-12-30
      #|
      #|资产总数：2 · 已过期：0 · 7 天内：0 · 30 天内：1 · 安全：1 · 未知：0
      #|
      #|## 本周要处理（0）
      #|
      #|（无）
      #|
      #|## 全部资产
      #|
      #|| 资产 | 类型 | 到期日 | 剩余天数 | 紧急程度 | 额度/备注 |
      #|| --- | --- | --- | --- | --- | --- |
      #|| OpenAI API 赠送额度 | API 额度 | 2027-01-28 | 29 | 30 天内 | $94.00 不用就清零 |
      #|| 腾讯云东京轻量服务器 | 云服务器 | 2027-02-06 | 38 | 安全 | 无限流量 自动续费已关 |
      #|
    ),
  )
}

///|
test "json report snapshot" {
  let today = @freebie-radar.parse_date("2026-12-30").unwrap()
  let assets = @freebie-radar.parse_assets(
    "{\"assets\": [{\"name\": \"OpenAI API 赠送额度\", \"kind\": \"API 额度\", \"due\": \"2027-01-28\", \"amount\": \"$94.00\", \"note\": \"不用就清零\", \"remind_days\": 7}]}",
  )
  let report = @freebie-radar.build_report(assets, today)
  inspect(
    @freebie-radar.render_json(report),
    content=(
      #|{
      #|  "reference_date": "2026-12-30",
      #|  "total": 1,
      #|  "counts": {"expired": 0, "within_7_days": 0, "within_30_days": 1, "safe": 0, "unknown": 0},
      #|  "due_this_week": [],
      #|  "assets": [
      #|    {"name": "OpenAI API 赠送额度", "kind": "API 额度", "due": "2027-01-28", "days_remaining": 29, "urgency": "within_30_days", "amount": "$94.00", "note": "不用就清零"}
      #|  ]
      #|}
      #|
    ),
  )
}

///|
test "selfcheck missing items" {
  let required = @freebie-radar.required_files()
  assert_eq(@freebie-radar.missing_items([]).length(), required.length())
  let all_present = required.map(fn(pair) { pair.0 })
  assert_eq(@freebie-radar.missing_items(all_present).length(), 0)
  assert_eq(
    @freebie-radar.missing_items(["README.md", "LICENSE"]).length(),
    required.length() - 2,
  )
}
