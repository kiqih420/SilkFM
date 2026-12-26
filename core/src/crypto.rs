use aes::Aes128;
use base64::{engine::general_purpose::STANDARD as BASE64, Engine as _};
use cipher::{block_padding::Pkcs7, BlockEncryptMut, KeyInit, KeyIvInit};
use md5::{Digest, Md5};
use num_bigint::BigUint;
use rand::Rng;

type Aes128CbcEnc = cbc::Encryptor<Aes128>;
type Aes128EcbEnc = ecb::Encryptor<Aes128>;

const IV: &[u8; 16] = b"0102030405060708";
const PRESET_KEY: &[u8; 16] = b"0CoJUm6Qyw8W8jud";
const EAPI_KEY: &[u8; 16] = b"e82ckenh8dichen8";
const BASE62: &[u8] = b"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

const RSA_MODULUS_HEX: &str = "00e0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7";
const RSA_PUB_EXP_HEX: &str = "010001";

pub fn encrypt_weapi(json_payload: &str) -> Vec<(String, String)> {
    let secret_key = random_base62(16);
    let first_pass = aes_cbc_base64(json_payload.as_bytes(), PRESET_KEY, IV);
    let params_val = aes_cbc_base64(first_pass.as_bytes(), secret_key.as_bytes(), IV);
    let reversed: String = secret_key.chars().rev().collect();
    let enc_sec_key = rsa_encrypt_no_padding(reversed.as_bytes());
    vec![
        ("params".to_string(), params_val),
        ("encSecKey".to_string(), enc_sec_key),
    ]
}

pub fn encrypt_eapi(api_path: &str, json_payload: &str) -> Vec<(String, String)> {
    let message = format!("nobody{}use{}md5forencrypt", api_path, json_payload);
    let mut hasher = Md5::new();
    hasher.update(message.as_bytes());
    let digest = hex::encode(hasher.finalize());
    let data = format!("{}-36cd479b6b5-{}-36cd479b6b5-{}", api_path, json_payload, digest);
    let encrypted = aes_ecb_hex_upper(data.as_bytes(), EAPI_KEY);
    vec![("params".to_string(), encrypted)]
}

fn random_base62(len: usize) -> String {
    let mut rng = rand::thread_rng();
    (0..len)
        .map(|_| BASE62[rng.gen_range(0..BASE62.len())] as char)
        .collect()
}

fn aes_cbc_base64(data: &[u8], key: &[u8], iv: &[u8]) -> String {
    let enc = Aes128CbcEnc::new_from_slices(key, iv).expect("valid AES-128-CBC key/iv");
    let ct = enc.encrypt_padded_vec_mut::<Pkcs7>(data);
    BASE64.encode(ct)
}

fn aes_ecb_hex_upper(data: &[u8], key: &[u8]) -> String {
    let enc = Aes128EcbEnc::new_from_slice(key).expect("valid AES-128-ECB key");
    let ct = enc.encrypt_padded_vec_mut::<Pkcs7>(data);
    hex::encode_upper(ct)
}

fn rsa_encrypt_no_padding(input: &[u8]) -> String {
    let m = BigUint::from_bytes_be(input);
    let e = BigUint::parse_bytes(RSA_PUB_EXP_HEX.as_bytes(), 16).expect("valid exp");
    let n = BigUint::parse_bytes(RSA_MODULUS_HEX.as_bytes(), 16).expect("valid mod");
    let res = m.modpow(&e, &n);
    let h = format!("{:x}", res);
    if h.len() >= 256 {
        h
    } else {
        format!("{:0>256}", h)
    }
}
