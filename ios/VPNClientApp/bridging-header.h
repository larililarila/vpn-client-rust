// Bridging header: declare the Rust C ABI from src/ffi.rs.
#import <Foundation/Foundation.h>
char *vpn_fetch_servers_json(int max_ping_checks);
char *vpn_fetch_subscription_json(const char *url);
char *vpn_version(void);
void vpn_free_string(char *ptr);
