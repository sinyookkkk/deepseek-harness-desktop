## Why

The installed-plugins list ends every row with an on/off switch, but the only uninstall entry lives inside the bundle's detail page. Removing one of several plugins means opening each row to find out whether it can be removed at all, then pressing 卸载 on that page; the list itself gives no hint that removal exists. The Host already owns the whole removal path: the client's `uninstall` action asks for confirmation, calls `pluginManager.removeBundle`, refreshes the inventory, and reports success, restart, or failure. Only the list entry is missing.

## What Changes

- Add an **Uninstall** control to each installed card, directly below the bundle switch in the card's end column, right-aligned.
- Show it only for removable listed bundles: `pkg.removable` and no `readOnlyReason`. Installation-carried and other Host-locked bundles keep their current row with no uninstall entry.
- Disable it while the bundle has a pending management action (`bundleBusy`: busy key, update, or a pending/checking install for that bundle).
- Route it through the existing `uninstall` action, so the shared confirmation, the `removeBundle` call, the inventory refresh, and the success, restart, and failure notices stay unchanged. No new Host API, no new confirmation copy, and no optimistic row removal.
- Reuse the existing `uninstall` and `uninstallLabel` locale keys in all shipped languages.
- Do not add an update button to the list. Updates stay on the bundle's detail page.

## Capabilities

### New Capabilities

- `plugin-manager/installed-list-actions`: the installed list exposes uninstall for removable bundles and withholds it for bundles the Host cannot remove, without changing the removal path.

### Modified Capabilities

None.

## Impact

- `E:\workspace\deepseek-harness`:
  - `packages/client/ui-plugin-manager/src/client/PluginManagerPage.tsx`: `PackageCard` gains an uninstall callback; `packageCard` wires it to `props.uninstall`; the card end column renders the control.
  - `packages/client/ui-plugin-manager/src/client/PluginManagerPage.module.css`: a column wrapper for the switch and the control, using the existing danger styling.
  - `packages/client/ui-plugin-manager/tests/components.client.spec.tsx`: list presence, absence, busy, and click tests; the detail-page tests stay as they are.
  - `packages/client/ui-plugin-manager/README.md` and `README.zh.md`: describe the list entry beside the existing removal text.
- `E:\workspace\deepseek-harness-desktop`: rebuild the runtime and the desktop installer (or use Import Runtime) so the client change reaches the desktop app. No Rust change.
- `manager-store.ts`, the shared confirmation dialog, and the Host `plugin-manager` service are unchanged.
- No new npm dependency, no session or profile format change, and no Host API change.
