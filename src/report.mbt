///|
/// A sorted view of the assets plus the counts the reports need.

///|
pub struct Report {
  today : Date
  assets : Array[Asset]
  expired : Int32
  within_7 : Int32
  within_30 : Int32
  safe : Int32
  unknown : Int32
  due_this_week : Array[Asset]
}

///|
pub fn build_report(assets : Array[Asset], today : Date) -> Report {
  let sorted = sort_assets(assets, today)
  let mut expired = 0
  let mut within_7 = 0
  let mut within_30 = 0
  let mut safe = 0
  let mut unknown = 0
  let due_this_week : Array[Asset] = []
  for asset in sorted {
    match urgency_of(days_remaining(asset, today)) {
      Expired => {
        expired = expired + 1
        due_this_week.push(asset)
      }
      Within7 => {
        within_7 = within_7 + 1
        due_this_week.push(asset)
      }
      Within30 => within_30 = within_30 + 1
      Safe => safe = safe + 1
      Unknown => unknown = unknown + 1
    }
  }
  {
    today,
    assets: sorted,
    expired,
    within_7,
    within_30,
    safe,
    unknown,
    due_this_week,
  }
}

///|
/// Render the Markdown report. The output is deterministic for a
/// fixed input and reference date, so it can be snapshot-tested.

///|
pub fn render_markdown(report : Report) -> String {
  let mut out = "# 白嫖雷达 Freebie Radar\n\n"
  out = out + "参考日期：\{date_to_string(report.today)}\n\n"
  out = out +
    "资产总数：\{report.assets.length()} · 已过期：\{report.expired} · 7 天内：\{report.within_7} · 30 天内：\{report.within_30} · 安全：\{report.safe} · 未知：\{report.unknown}\n\n"
  out = out + "## 本周要处理（\{report.due_this_week.length()}）\n\n"
  if report.due_this_week.is_empty() {
    out = out + "（无）\n\n"
  } else {
    for asset in report.due_this_week {
      out = out + "- \{asset.name}（\{due_text(asset)}）\n"
    }
    out = out + "\n"
  }
  out = out + "## 全部资产\n\n"
  out = out +
    "| 资产 | 类型 | 到期日 | 剩余天数 | 紧急程度 | 额度/备注 |\n"
  out = out + "| --- | --- | --- | --- | --- | --- |\n"
  for asset in report.assets {
    let urgency = urgency_of(days_remaining(asset, report.today))
    out = out +
      "| \{asset.name} | \{asset.kind} | \{due_text(asset)} | \{days_text(asset, report.today)} | \{urgency_label(urgency)} | \{asset.amount} \{asset.note} |\n"
  }
  out
}

///|
/// Render the JSON report (same data as the Markdown report).

///|
pub fn render_json(report : Report) -> String {
  let mut out = "{\n"
  out = out + "  \"reference_date\": \"\{date_to_string(report.today)}\",\n"
  out = out + "  \"total\": \{report.assets.length()},\n"
  out = out +
    "  \"counts\": {\"expired\": \{report.expired}, \"within_7_days\": \{report.within_7}, \"within_30_days\": \{report.within_30}, \"safe\": \{report.safe}, \"unknown\": \{report.unknown}},\n"
  out = out + "  \"due_this_week\": ["
  let mut first = true
  for asset in report.due_this_week {
    if !first {
      out = out + ", "
    }
    first = false
    out = out + "\"\{json_escape(asset.name)}\""
  }
  out = out + "],\n"
  out = out + "  \"assets\": ["
  first = true
  for asset in report.assets {
    if !first {
      out = out + ","
    }
    first = false
    let urgency = urgency_of(days_remaining(asset, report.today))
    out = out + "\n    {"
    out = out + "\"name\": \"\{json_escape(asset.name)}\", "
    out = out + "\"kind\": \"\{json_escape(asset.kind)}\", "
    out = out + "\"due\": \{due_json(asset)}, "
    out = out + "\"days_remaining\": \{days_json(asset, report.today)}, "
    out = out + "\"urgency\": \"\{urgency_key(urgency)}\", "
    out = out + "\"amount\": \"\{json_escape(asset.amount)}\", "
    out = out + "\"note\": \"\{json_escape(asset.note)}\""
    out = out + "}"
  }
  if !report.assets.is_empty() {
    out = out + "\n  "
  }
  out = out + "]\n}\n"
  out
}

///|
fn due_text(asset : Asset) -> String {
  match asset.due {
    Some(due) => date_to_string(due)
    None => "未公布"
  }
}

///|
fn days_text(asset : Asset, today : Date) -> String {
  match days_remaining(asset, today) {
    Some(d) => "\{d}"
    None => "—"
  }
}

///|
fn due_json(asset : Asset) -> String {
  match asset.due {
    Some(due) => "\"\{date_to_string(due)}\""
    None => "null"
  }
}

///|
fn days_json(asset : Asset, today : Date) -> String {
  match days_remaining(asset, today) {
    Some(d) => "\{d}"
    None => "null"
  }
}

///|
/// Escape a string for inclusion in a JSON string literal.

///|
pub fn json_escape(text : String) -> String {
  text
  .replace(old="\\", new="\\\\")
  .replace(old="\"", new="\\\"")
  .replace(old="\n", new="\\n")
  .replace(old="\r", new="\\r")
  .replace(old="\t", new="\\t")
}
