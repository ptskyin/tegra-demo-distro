# OpenSSL 3.5+ removed the ENGINE API symbols and marks them deprecated;
# sbsigntools compiles with -Werror and only uses ENGINE for --engine hardware keys.
CFLAGS:append = " -DOPENSSL_ENGINE_STUBS -Wno-error=deprecated-declarations"
