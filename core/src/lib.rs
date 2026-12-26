mod crypto;
mod lrc;
mod models;
mod netease;

use netease::NeteaseClient;
use serde::Serialize;
use serde_json::json;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::sync::OnceLock;

fn client() -> &'static NeteaseClient {
    static INSTANCE: OnceLock<NeteaseClient> = OnceLock::new();
    INSTANCE.get_or_init(NeteaseClient::new)
}

fn to_c_json<T: Serialize>(res: Result<T, String>) -> *mut c_char {
    let val = match res {
        Ok(data) => json!({ "ok": true, "data": data }),
        Err(err) => json!({ "ok": false, "error": err }),
    };
    let s = serde_json::to_string(&val).unwrap_or_else(|_| "{\"ok\":false,\"error\":\"json\"}".into());
    CString::new(s).unwrap().into_raw()
}

fn read_str(ptr: *const c_char) -> String {
    if ptr.is_null() {
        return String::new();
    }
    unsafe { CStr::from_ptr(ptr).to_string_lossy().into_owned() }
}

#[no_mangle]
pub extern "C" fn pt_refresh_profile() -> *mut c_char {
    to_c_json(client().refresh_profile())
}

#[no_mangle]
pub extern "C" fn pt_create_qr() -> *mut c_char {
    to_c_json(client().create_qr())
}

#[no_mangle]
pub extern "C" fn pt_check_qr(unikey: *const c_char) -> *mut c_char {
    let k = read_str(unikey);
    to_c_json(client().check_qr(&k))
}

#[no_mangle]
pub extern "C" fn pt_login_cookie(raw: *const c_char) -> *mut c_char {
    let s = read_str(raw);
    to_c_json(client().login_with_cookie(&s))
}

#[no_mangle]
pub extern "C" fn pt_logout() -> *mut c_char {
    client().logout();
    to_c_json(Ok(true))
}

#[no_mangle]
pub extern "C" fn pt_personal_fm() -> *mut c_char {
    to_c_json(client().get_personal_fm())
}

#[no_mangle]
pub extern "C" fn pt_search(keyword: *const c_char) -> *mut c_char {
    let kw = read_str(keyword);
    to_c_json(client().search_songs(&kw))
}

#[no_mangle]
pub extern "C" fn pt_song_url(song_id: i64) -> *mut c_char {
    to_c_json(client().get_song_url(song_id).map(|url| json!({ "url": url })))
}

#[no_mangle]
pub extern "C" fn pt_lyrics(song_id: i64) -> *mut c_char {
    to_c_json(Ok(client().get_lyrics(song_id)))
}

#[no_mangle]
pub extern "C" fn pt_liked_ids(user_id: i64) -> *mut c_char {
    to_c_json(Ok(client().get_liked_ids(user_id)))
}

#[no_mangle]
pub extern "C" fn pt_liked_tracks(user_id: i64) -> *mut c_char {
    to_c_json(client().get_liked_tracks(user_id))
}

#[no_mangle]
pub extern "C" fn pt_user_playlists(user_id: i64) -> *mut c_char {
    to_c_json(client().get_user_playlists(user_id))
}

#[no_mangle]
pub extern "C" fn pt_playlist_tracks(playlist_id: i64) -> *mut c_char {
    to_c_json(client().get_playlist_tracks(playlist_id))
}

#[no_mangle]
pub extern "C" fn pt_toggle_like(song_id: i64, like: bool) -> *mut c_char {
    to_c_json(Ok(client().toggle_like(song_id, like)))
}

#[no_mangle]
pub extern "C" fn pt_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}
