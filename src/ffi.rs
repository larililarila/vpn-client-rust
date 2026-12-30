//! C ABI for Swift. Keep it tiny and blocking — Swift calls it from a
//! background queue and frees the returned string with `vpn_free_string`.

use std::ffi::{c_char, CString};
use std::os::raw::c_int;

fn to_c(s: String) -> *mut c_char {
    CString::new(s).unwrap_or_else(|_| CString::new("[]").unwrap()).into_raw()
}

/// JSON array of servers (VPNGate, ping-checked, sorted). Never null.
#[no_mangle]
pub extern "C" fn vpn_fetch_servers_json(max_ping_checks: c_int) -> *mut c_char {
    let limit = if max_ping_checks > 0 {
        max_ping_checks as usize
    } else {
        30
    };
    let servers = crate::load_free_servers(limit);
    to_c(serde_json::to_string(&servers).unwrap_or_else(|_| "[]".into()))
}

/// JSON array parsed from a subscription URL, or `{"error":"..."}` on failure.
#[no_mangle]
pub extern "C" fn vpn_fetch_subscription_json(url: *const c_char) -> *mut c_char {
    // SAFETY: Swift passes a valid NUL-terminated string for the call duration.
    let url = unsafe {
        if url.is_null() {
            return to_c("{\"error\":\"null url\"}".into());
        }
        std::ffi::CStr::from_ptr(url).to_string_lossy().into_owned()
    };
    match crate::fetch::fetch_subscription(&url) {
        Ok(servers) => to_c(serde_json::to_string(&servers).unwrap_or_else(|_| "[]".into())),
        Err(e) => to_c(serde_json::json!({ "error": e }).to_string()),
    }
}

#[no_mangle]
pub extern "C" fn vpn_version() -> *mut c_char {
    to_c(env!("CARGO_PKG_VERSION").to_string())
}

/// # Safety
/// `ptr` must come from one of the `vpn_*_json` / `vpn_version` functions.
#[no_mangle]
pub unsafe extern "C" fn vpn_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        drop(CString::from_raw(ptr));
    }
}
