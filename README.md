> [!WARNING]
> **Kora Framework is in alpha and actively being developed.**
>
> This resource is a work in progress. Features may be incomplete or unstable,
> and APIs, configuration, and behavior may change. It is not ready for production use.
>
> **Help shape Kora:** try it out, share feedback, report bugs through this
> repository’s Issues, and contribute improvements through pull requests.

# kora_police

Police / law-enforcement job for Kora servers. Documentation is in [`.workspace/docs/`](.workspace/docs/index.md).

## Install

1. Install with the [Kora installer](https://github.com/KoraFiveM/kora-installer) or the [txAdmin recipe](https://github.com/KoraFiveM/txAdminRecipe), or copy this folder into your `resources` directory.
2. Make sure its dependencies start first: `kora_lib`, `kora_sql`, `kora_core`, `kora_dispatch`, `kora_inventory`, `kora_target`.
3. Add `ensure kora_police` to your `server.cfg`.

## Configuration

Settings live in `config.lua`, `shared/config.lua`. Debug output is off by default.
