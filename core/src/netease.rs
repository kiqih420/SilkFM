use crate::crypto::{encrypt_eapi, encrypt_weapi};
use crate::lrc::parse_lrc;
use crate::models::*;
use directories::ProjectDirs;
use rand::RngCore;
use reqwest::blocking::Client;
use reqwest::header::{COOKIE, ORIGIN, REFERER, SET_COOKIE, USER_AGENT};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::fs;
use std::path::PathBuf;
use std::sync::{Arc, Mutex};
use std::time::Duration;

const BASE_URL: &str = "https://music.163.com";
const EAPI_BASE_URL: &str = "https://interfacepc.music.163.com";
const PC_APP_VERSION: &str = "3.1.29.205117";
const PC_OS_VERSION: &str = "Microsoft-Windows-10-Professional-build-19045-64bit";
const PC_CHANNEL: &str = "netease";
const DESKTOP_UA: &str = "Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Safari/537.36 Chrome/91.0.4472.164 NeteaseMusicDesktop/3.1.29.205117";
const WEAPI_UA: &str = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36 Edg/124.0.0.0";

struct State {
    cookies: HashMap<String, String>,
    qr_cookies: HashMap<String, String>,
}

#[derive(Clone)]
pub struct NeteaseClient {
    http: Client,
    state: Arc<Mutex<State>>,
    session_path: PathBuf,
}

impl NeteaseClient {
    pub fn new() -> Self {
        let http = Client::builder()
            .timeout(Duration::from_secs(15))
            .redirect(reqwest::redirect::Policy::none())
            .build()
            .expect("reqwest client");

        let session_path = ProjectDirs::from("com", "local", "SilkFM")
            .map(|d| d.config_dir().join("session.json"))
            .unwrap_or_else(|| PathBuf::from("session.json"));

        let mut cookies = load_session(&session_path);
        apply_pc_identity(&mut cookies);
        save_session(&session_path, &cookies);

        Self {
            http,
            state: Arc::new(Mutex::new(State {
                cookies,
                qr_cookies: HashMap::new(),
            })),
            session_path,
        }
    }

    fn cookie_header(cookies: &HashMap<String, String>) -> String {
        cookies
            .iter()
            .map(|(k, v)| format!("{}={}", k, v))
            .collect::<Vec<_>>()
            .join("; ")
    }

    fn merge_set_cookies(target: &mut HashMap<String, String>, resp: &reqwest::blocking::Response) {
        for val in resp.headers().get_all(SET_COOKIE).iter() {
            if let Ok(s) = val.to_str() {
                if let Some(kv) = s.split(';').next() {
                    if let Some((k, v)) = kv.split_once('=') {
                        let k = k.trim();
                        let v = v.trim();
                        if !k.is_empty() && !v.is_empty() {
                            target.insert(k.to_string(), v.to_string());
                        }
                    }
                }
            }
        }
    }

    fn send_form(
        &self,
        url: &str,
        form: Vec<(String, String)>,
        cookies: &mut HashMap<String, String>,
        ua: &str,
    ) -> Result<Value, String> {
        let resp = self
            .http
            .post(url)
            .header(USER_AGENT, ua)
            .header(REFERER, format!("{}/", BASE_URL))
            .header(ORIGIN, BASE_URL)
            .header(COOKIE, Self::cookie_header(cookies))
            .form(&form)
            .send()
            .map_err(|e| format!("网络错误: {}", e))?;

        Self::merge_set_cookies(cookies, &resp);
        let text = resp.text().map_err(|e| format!("读取失败: {}", e))?;
        serde_json::from_str::<Value>(&text).map_err(|e| format!("解析失败: {}", e))
    }

    fn post_weapi(&self, path: &str, mut payload: Value) -> Result<Value, String> {
        let (csrf, mut cookies) = {
            let st = self.state.lock().unwrap();
            let csrf = st
                .cookies
                .get("__csrf")
                .or_else(|| st.cookies.get("__csrf_token"))
                .cloned()
                .unwrap_or_default();
            (csrf, st.cookies.clone())
        };
        if let Some(obj) = payload.as_object_mut() {
            obj.entry("csrf_token").or_insert_with(|| json!(csrf));
        }
        let json_str = serde_json::to_string(&payload).map_err(|e| e.to_string())?;
        let form = encrypt_weapi(&json_str);
        let url = format!("{}{}?csrf_token={}", BASE_URL, path, csrf);
        let val = self.send_form(&url, form, &mut cookies, WEAPI_UA)?;

        let mut st = self.state.lock().unwrap();
        for (k, v) in cookies {
            st.cookies.insert(k, v);
        }
        save_session(&self.session_path, &st.cookies);
        Ok(val)
    }

    fn post_eapi(&self, api_path: &str, mut payload: Value) -> Result<Value, String> {
        let mut cookies = self.state.lock().unwrap().cookies.clone();
        let req_id = format!("{:08x}", rand::random::<u32>());
        let header_obj = json!({
            "osver": PC_OS_VERSION,
            "deviceId": cookies.get("deviceId").cloned().unwrap_or_default(),
            "appver": PC_APP_VERSION,
            "versioncode": "140",
            "mobilename": "",
            "buildver": "1730000000",
            "resolution": "1920x1080",
            "__csrf": cookies.get("__csrf").cloned().unwrap_or_default(),
            "os": "pc",
            "channel": PC_CHANNEL,
            "requestId": req_id,
        });
        if let Some(obj) = payload.as_object_mut() {
            obj.insert("header".to_string(), header_obj);
        }
        let json_str = serde_json::to_string(&payload).map_err(|e| e.to_string())?;
        let form = encrypt_eapi(api_path, &json_str);
        let url = format!("{}{}", EAPI_BASE_URL, api_path.replace("/api/", "/eapi/"));
        let val = self.send_form(&url, form, &mut cookies, DESKTOP_UA)?;

        let mut st = self.state.lock().unwrap();
        for (k, v) in cookies {
            st.cookies.insert(k, v);
        }
        save_session(&self.session_path, &st.cookies);
        Ok(val)
    }

    pub fn create_qr(&self) -> Result<QrSession, String> {
        let mut qr_cookies = HashMap::new();
        apply_pc_identity(&mut qr_cookies);
        let url = format!("{}/api/login/qrcode/unikey", BASE_URL);
        let val = self.send_form(&url, vec![("type".into(), "1".into())], &mut qr_cookies, DESKTOP_UA)?;
        let unikey = val
            .get("unikey")
            .and_then(|v| v.as_str())
            .ok_or("获取二维码失败")?
            .to_string();
        self.state.lock().unwrap().qr_cookies = qr_cookies;
        Ok(QrSession {
            qr_url: format!("https://music.163.com/login?codekey={}", unikey),
            unikey,
        })
    }

    pub fn check_qr(&self, unikey: &str) -> Result<QrStatus, String> {
        let mut qr_cookies = self.state.lock().unwrap().qr_cookies.clone();
        let url = format!("{}/api/login/qrcode/client/login", BASE_URL);
        let val = self.send_form(
            &url,
            vec![("key".into(), unikey.into()), ("type".into(), "1".into())],
            &mut qr_cookies,
            DESKTOP_UA,
        )?;
        let code = val.get("code").and_then(|v| v.as_i64()).unwrap_or(0);
        if code == 803 {
            {
                let mut st = self.state.lock().unwrap();
                st.cookies = qr_cookies;
                apply_pc_identity(&mut st.cookies);
                save_session(&self.session_path, &st.cookies);
            }
            let user = self.refresh_profile().ok();
            return Ok(QrStatus { code, user });
        }
        self.state.lock().unwrap().qr_cookies = qr_cookies;
        Ok(QrStatus { code, user: None })
    }

    pub fn login_with_cookie(&self, raw: &str) -> Result<UserProfile, String> {
        let trimmed = raw.trim();
        if trimmed.is_empty() {
            return Err("Cookie 不能为空".into());
        }
        let mut next = HashMap::new();
        apply_pc_identity(&mut next);
        if trimmed.contains('=') {
            for part in trimmed.split(';') {
                if let Some((k, v)) = part.split_once('=') {
                    let k = k.trim();
                    let v = v.trim();
                    if !k.is_empty() && !v.is_empty() {
                        next.insert(k.to_string(), v.to_string());
                    }
                }
            }
        } else {
            next.insert("MUSIC_U".to_string(), trimmed.to_string());
        }
        if !next.contains_key("MUSIC_U") {
            return Err("缺少 MUSIC_U 字段".into());
        }
        let prev = {
            let mut st = self.state.lock().unwrap();
            std::mem::replace(&mut st.cookies, next)
        };
        match self.refresh_profile() {
            Ok(u) if u.is_logged_in => {
                save_session(&self.session_path, &self.state.lock().unwrap().cookies);
                Ok(u)
            }
            Ok(_) => {
                self.state.lock().unwrap().cookies = prev;
                Err("Cookie 无效或已过期".into())
            }
            Err(e) => {
                self.state.lock().unwrap().cookies = prev;
                Err(e)
            }
        }
    }

    pub fn logout(&self) {
        let mut st = self.state.lock().unwrap();
        st.cookies.clear();
        apply_pc_identity(&mut st.cookies);
        st.qr_cookies.clear();
        save_session(&self.session_path, &st.cookies);
    }

    pub fn refresh_profile(&self) -> Result<UserProfile, String> {
        let val = self.post_weapi("/weapi/w/nuser/account/get", json!({}))?;
        let p = val.get("profile");
        let user_id = p
            .and_then(|x| x.get("userId"))
            .and_then(|v| v.as_i64())
            .unwrap_or(0);
        let nickname = p
            .and_then(|x| x.get("nickname"))
            .and_then(|v| v.as_str())
            .unwrap_or("")
            .to_string();
        if user_id <= 0 || nickname.is_empty() {
            return Ok(UserProfile::default());
        }
        let avatar_url = http_to_https(
            p.and_then(|x| x.get("avatarUrl"))
                .and_then(|v| v.as_str())
                .unwrap_or(""),
        );
        let is_vip = p.and_then(|x| x.get("vipType")).and_then(|v| v.as_i64()).unwrap_or(0) > 0;
        Ok(UserProfile {
            is_logged_in: true,
            user_id,
            nickname,
            avatar_url,
            is_vip,
        })
    }

    pub fn get_personal_fm(&self) -> Result<Vec<TrackItem>, String> {
        let mut all = Vec::new();
        let mut seen = std::collections::HashSet::new();
        // Fetch up to 3 batches so the FM list is always full (6-12 songs)
        for _ in 0..3 {
            if let Ok(val) = self.post_weapi("/weapi/v1/radio/get", json!({})) {
                if let Some(arr) = val.get("data").and_then(|v| v.as_array()) {
                    for s in arr {
                        let t = parse_track(s);
                        if t.id > 0 && seen.insert(t.id) {
                            all.push(t);
                        }
                    }
                }
            }
            if all.len() >= 9 {
                break;
            }
        }
        // Fallback/supplement with personalized new songs if not logged in or FM returned too few
        if all.len() < 6 {
            if let Ok(val) = self.post_weapi(
                "/weapi/personalized/newsong",
                json!({ "type": "recommend", "limit": 12, "areaId": 0 }),
            ) {
                if let Some(arr) = val.get("result").and_then(|v| v.as_array()) {
                    for item in arr {
                        let song_obj = item.get("song").unwrap_or(item);
                        let mut t = parse_track(song_obj);
                        if t.cover_url.is_empty() {
                            t.cover_url = http_to_https(
                                item.get("picUrl").and_then(|v| v.as_str()).unwrap_or(""),
                            );
                        }
                        if t.id > 0 && seen.insert(t.id) {
                            all.push(t);
                        }
                    }
                }
            }
        }
        Ok(all)
    }

    pub fn get_liked_tracks(&self, user_id: i64) -> Result<Vec<TrackItem>, String> {
        // First playlist of a user is always "我喜欢的音乐"
        let pl_val = self.post_weapi(
            "/weapi/user/playlist",
            json!({ "uid": user_id, "limit": 5, "offset": 0 }),
        )?;
        let liked_pl_id = pl_val
            .get("playlist")
            .and_then(|v| v.as_array())
            .and_then(|arr| arr.first())
            .and_then(|p| p.get("id"))
            .and_then(|v| v.as_i64())
            .ok_or("未找到「我喜欢的音乐」歌单")?;

        let detail = self.post_weapi(
            "/weapi/v6/playlist/detail",
            json!({ "id": liked_pl_id, "n": 200, "s": 0 }),
        )?;
        let pl = detail.get("playlist");
        let inline: Vec<TrackItem> = pl
            .and_then(|p| p.get("tracks"))
            .and_then(|v| v.as_array())
            .map(|arr| arr.iter().map(parse_track).filter(|t| t.id > 0).collect())
            .unwrap_or_default();

        let track_ids: Vec<i64> = pl
            .and_then(|p| p.get("trackIds"))
            .and_then(|v| v.as_array())
            .map(|arr| {
                arr.iter()
                    .filter_map(|x| x.get("id").and_then(|v| v.as_i64()))
                    .take(200)
                    .collect()
            })
            .unwrap_or_default();

        if track_ids.len() > inline.len() && !track_ids.is_empty() {
            let mut full = Vec::with_capacity(track_ids.len());
            for chunk in track_ids.chunks(100) {
                let c_arr: Vec<Value> = chunk.iter().map(|id| json!({ "id": *id })).collect();
                let c_param = serde_json::to_string(&c_arr).unwrap_or_else(|_| "[]".into());
                if let Ok(d) = self.post_weapi("/weapi/v3/song/detail", json!({ "c": c_param })) {
                    if let Some(songs) = d.get("songs").and_then(|v| v.as_array()) {
                        for s in songs {
                            let t = parse_track(s);
                            if t.id > 0 {
                                full.push(t);
                            }
                        }
                    }
                }
            }
            if !full.is_empty() {
                return Ok(full);
            }
        }
        Ok(inline)
    }

    pub fn get_user_playlists(&self, user_id: i64) -> Result<Vec<PlaylistItem>, String> {
        let val = self.post_weapi(
            "/weapi/user/playlist",
            json!({ "uid": user_id, "limit": 60, "offset": 0, "includeVideo": true }),
        )?;
        let list = val
            .get("playlist")
            .and_then(|v| v.as_array())
            .cloned()
            .unwrap_or_default();
        Ok(list
            .into_iter()
            .map(|p| PlaylistItem {
                id: p.get("id").and_then(|v| v.as_i64()).unwrap_or(0),
                name: p.get("name").and_then(|v| v.as_str()).unwrap_or("").to_string(),
                cover_url: http_to_https(p.get("coverImgUrl").and_then(|v| v.as_str()).unwrap_or("")),
                track_count: p.get("trackCount").and_then(|v| v.as_i64()).unwrap_or(0),
                creator_name: p
                    .pointer("/creator/nickname")
                    .and_then(|v| v.as_str())
                    .unwrap_or("")
                    .to_string(),
                is_subscribed: p.get("subscribed").and_then(|v| v.as_bool()).unwrap_or(false),
            })
            .filter(|p| p.id > 0)
            .collect())
    }

    pub fn get_playlist_tracks(&self, playlist_id: i64) -> Result<Vec<TrackItem>, String> {
        let detail = self.post_weapi(
            "/weapi/v6/playlist/detail",
            json!({ "id": playlist_id, "n": 200, "s": 0 }),
        )?;
        let pl = detail.get("playlist");
        let inline: Vec<TrackItem> = pl
            .and_then(|p| p.get("tracks"))
            .and_then(|v| v.as_array())
            .map(|arr| arr.iter().map(parse_track).filter(|t| t.id > 0).collect())
            .unwrap_or_default();

        let track_ids: Vec<i64> = pl
            .and_then(|p| p.get("trackIds"))
            .and_then(|v| v.as_array())
            .map(|arr| {
                arr.iter()
                    .filter_map(|x| x.get("id").and_then(|v| v.as_i64()))
                    .take(200)
                    .collect()
            })
            .unwrap_or_default();

        if track_ids.len() > inline.len() && !track_ids.is_empty() {
            let mut full = Vec::with_capacity(track_ids.len());
            for chunk in track_ids.chunks(100) {
                let c_arr: Vec<Value> = chunk.iter().map(|id| json!({ "id": *id })).collect();
                let c_param = serde_json::to_string(&c_arr).unwrap_or_else(|_| "[]".into());
                if let Ok(d) = self.post_weapi("/weapi/v3/song/detail", json!({ "c": c_param })) {
                    if let Some(songs) = d.get("songs").and_then(|v| v.as_array()) {
                        for s in songs {
                            let t = parse_track(s);
                            if t.id > 0 {
                                full.push(t);
                            }
                        }
                    }
                }
            }
            if !full.is_empty() {
                return Ok(full);
            }
        }
        Ok(inline)
    }

    pub fn search_songs(&self, keyword: &str) -> Result<Vec<TrackItem>, String> {
        let payload = json!({
            "s": keyword,
            "type": 1,
            "limit": 30,
            "offset": 0,
            "total": true
        });
        let val = match self.post_eapi("/api/cloudsearch/pc", payload.clone()) {
            Ok(v) if v.get("code").and_then(|c| c.as_i64()) == Some(200) => v,
            _ => self.post_weapi("/weapi/cloudsearch/get/web", payload)?,
        };
        let arr = val
            .pointer("/result/songs")
            .and_then(|v| v.as_array())
            .cloned()
            .unwrap_or_default();
        Ok(arr.iter().map(parse_track).filter(|t| t.id > 0).collect())
    }

    pub fn get_song_url(&self, song_id: i64) -> Result<String, String> {
        let payload = json!({
            "ids": format!("[{}]", song_id),
            "level": "exhigh",
            "encodeType": "mp3",
        });
        let val = match self.post_eapi("/api/song/enhance/player/url/v1", payload.clone()) {
            Ok(v)
                if v.pointer("/data/0/url")
                    .and_then(|u| u.as_str())
                    .map(|s| !s.is_empty())
                    .unwrap_or(false) =>
            {
                v
            }
            _ => self.post_weapi("/weapi/song/enhance/player/url/v1", payload)?,
        };
        let url = val
            .pointer("/data/0/url")
            .and_then(|v| v.as_str())
            .unwrap_or("");
        if url.is_empty() {
            return Err("该歌曲暂无版权或需会员".into());
        }
        Ok(http_to_https(url))
    }

    pub fn get_lyrics(&self, song_id: i64) -> Vec<LyricLine> {
        let Ok(val) = self.post_weapi(
            "/weapi/song/lyric/v1",
            json!({ "id": song_id, "lv": -1, "tv": -1, "rv": -1, "yv": -1, "cp": false }),
        ) else {
            return Vec::new();
        };
        let lrc = val.pointer("/lrc/lyric").and_then(|v| v.as_str()).unwrap_or("");
        let tlyric = val.pointer("/tlyric/lyric").and_then(|v| v.as_str()).unwrap_or("");
        parse_lrc(lrc, tlyric)
    }

    pub fn get_liked_ids(&self, user_id: i64) -> Vec<i64> {
        self.post_weapi("/weapi/song/like/get", json!({ "uid": user_id }))
            .ok()
            .and_then(|v| v.get("ids").and_then(|a| a.as_array()).cloned())
            .map(|arr| arr.iter().filter_map(|x| x.as_i64()).collect())
            .unwrap_or_default()
    }

    pub fn toggle_like(&self, song_id: i64, like: bool) -> bool {
        self.post_weapi(
            "/weapi/radio/like",
            json!({ "alg": "itembased", "trackId": song_id, "like": like, "time": "3" }),
        )
        .ok()
        .and_then(|v| v.get("code").and_then(|c| c.as_i64()))
            == Some(200)
    }
}

fn parse_track(s: &Value) -> TrackItem {
    let id = s.get("id").and_then(|v| v.as_i64()).unwrap_or(0);
    let name = s.get("name").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let artists = s
        .get("ar")
        .or_else(|| s.get("artists"))
        .and_then(|v| v.as_array())
        .map(|arr| {
            arr.iter()
                .filter_map(|a| a.get("name").and_then(|n| n.as_str()))
                .collect::<Vec<_>>()
                .join(" / ")
        })
        .unwrap_or_default();
    let al = s.get("al").or_else(|| s.get("album"));
    let album = al
        .and_then(|a| a.get("name"))
        .and_then(|v| v.as_str())
        .unwrap_or("")
        .to_string();
    let cover_url = http_to_https(
        al.and_then(|a| a.get("picUrl"))
            .and_then(|v| v.as_str())
            .unwrap_or(""),
    );
    let duration_ms = s
        .get("dt")
        .or_else(|| s.get("duration"))
        .and_then(|v| v.as_i64())
        .unwrap_or(0);
    TrackItem {
        id,
        name,
        artists,
        album,
        cover_url,
        duration_ms,
    }
}

fn http_to_https(url: &str) -> String {
    if let Some(rest) = url.strip_prefix("http://") {
        format!("https://{}", rest)
    } else {
        url.to_string()
    }
}

fn apply_pc_identity(cookies: &mut HashMap<String, String>) {
    cookies.insert("os".into(), "pc".into());
    cookies.insert("appver".into(), PC_APP_VERSION.into());
    cookies.insert("osver".into(), PC_OS_VERSION.into());
    cookies.insert("channel".into(), PC_CHANNEL.into());
    if !cookies.contains_key("deviceId") {
        let mut bytes = [0u8; 16];
        rand::thread_rng().fill_bytes(&mut bytes);
        cookies.insert("deviceId".into(), hex::encode(bytes));
    }
}

fn load_session(path: &PathBuf) -> HashMap<String, String> {
    fs::read_to_string(path)
        .ok()
        .and_then(|s| serde_json::from_str(&s).ok())
        .unwrap_or_default()
}

fn save_session(path: &PathBuf, cookies: &HashMap<String, String>) {
    if let Some(parent) = path.parent() {
        let _ = fs::create_dir_all(parent);
    }
    if let Ok(json) = serde_json::to_string(cookies) {
        let tmp = path.with_extension("json.tmp");
        if fs::write(&tmp, json).is_ok() {
            let _ = fs::rename(&tmp, path);
        }
    }
}
