# Private iPhone test tooling

This branch preserves the optional build entry point and HTTPS relay used for a separate local workspace. It is independent of the normal app builds and the hosted demo.

The relay serves a dedicated local Supabase instance and reads its access route and TLS material at runtime from a directory supplied by the operator. Provision a fresh certificate and random route per workspace. The iOS entry point reads the relay URL, public client key and certificate from build definitions. Keep local build definitions, TLS private keys, route secrets, sign-in details and user data outside Git.
