use crate::models::LyricLine;
use std::collections::BTreeMap;

pub fn parse_lrc(lrc: &str, tlyric: &str) -> Vec<LyricLine> {
    let main = parse_map(lrc);
    let trans = parse_map(tlyric);
    let mut lines = Vec::with_capacity(main.len());
    for (time_ms, text) in main {
        let mut t = trans.get(&time_ms).cloned().unwrap_or_default();
        if t.is_empty() && !trans.is_empty() {
            if let Some((_, v)) = trans
                .iter()
                .find(|(k, _)| (*k - time_ms).abs() <= 400)
            {
                t = v.clone();
            }
        }
        lines.push(LyricLine {
            time_ms,
            text,
            trans: t,
        });
    }
    lines
}

fn parse_map(raw: &str) -> BTreeMap<i64, String> {
    let mut map = BTreeMap::new();
    for line in raw.lines() {
        let mut rest = line.trim();
        let mut times = Vec::new();
        while let Some(stripped) = rest.strip_prefix('[') {
            let Some(end) = stripped.find(']') else {
                break;
            };
            let tag = &stripped[..end];
            if let Some(ms) = parse_time_tag(tag) {
                times.push(ms);
                rest = stripped[end + 1..].trim();
            } else {
                break;
            }
        }
        if times.is_empty() || rest.is_empty() {
            continue;
        }
        for t in times {
            map.insert(t, rest.to_string());
        }
    }
    map
}

fn parse_time_tag(tag: &str) -> Option<i64> {
    let (m_str, rest) = tag.split_once(':')?;
    let m: i64 = m_str.parse().ok()?;
    let (s_str, ms_str) = if let Some(pair) = rest.split_once('.') {
        pair
    } else if let Some(pair) = rest.split_once(':') {
        pair
    } else {
        (rest, "0")
    };
    let s: i64 = s_str.parse().ok()?;
    let ms: i64 = match ms_str.len() {
        0 => 0,
        1 => ms_str.parse::<i64>().ok()? * 100,
        2 => ms_str.parse::<i64>().ok()? * 10,
        _ => ms_str[..3].parse::<i64>().ok()?,
    };
    Some(m * 60_000 + s * 1000 + ms)
}
