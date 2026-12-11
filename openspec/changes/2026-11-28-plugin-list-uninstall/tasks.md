## 1. List behavior tests

- [x] 1.1 Add a test in `E:\workspace\deepseek-harness\packages\client\ui-plugin-manager\tests\components.client.spec.tsx` that renders the default removable `pkg()` and asserts the installed card contains an uninstall button named `en.uninstallLabel` for that bundle, alongside the existing switch; cover a selected-only `pkg({ installed: false, removable: true })` in the same test, then verify with `pnpm exec vitest run packages/client/ui-plugin-manager/tests/components.client.spec.tsx -t "installed"` and see it fail before the component change
- [x] 1.2 Extend the test to click the card's uninstall button and assert `actions.uninstall` was called once with the package name, the list is still shown, and no `[data-plugin-detail]` page opened; verify the test passes
- [x] 1.3 Add a test that a `pkg({ removable: false })` card and a `pkg({ readOnlyReason: 'management-required' })` card expose no uninstall button, while the switch and status stay as they are; verify the test passes and the existing official-bundle test still sees no detail-page uninstall
- [x] 1.4 Add a test that `set({ busy: [name] })` disables the card's uninstall button and clearing the busy key enables it again; verify the test passes
- [x] 1.5 Run the existing detail uninstall test (`uninstalls from it`) and the official-bundle test to confirm the detail path and its disabled read-only button are unchanged; verify both pass

## 2. List card implementation

- [x] 2.1 Add `onUninstall` to `PackageCard` in `packages/client/ui-plugin-manager/src/client/PluginManagerPage.tsx`, wrap the switch in a `.cardActions` column, and render `Button variant="ghost" size="sm" className={css.danger}` with the trash icon and `t('uninstall')` only when `pkg.removable && pkg.readOnlyReason === undefined`, disabled by `busy`, with `aria-label={t('uninstallLabel', { name: title })}`; verify 1.1, 1.3, and 1.4 pass
- [x] 2.2 Pass `onUninstall={() => { props.uninstall(pkg.name) }}` from `packageCard`; verify 1.2 passes and no store change was needed
- [x] 2.3 Add `.cardActions { display: flex; flex-direction: column; align-items: flex-end; gap: 4px; }` to `packages/client/ui-plugin-manager/src/client/PluginManagerPage.module.css`, keeping `.cardEnd` as the positioned row above the stretched title; verify in the browser that the switch is on top, the uninstall button below and right-aligned, and the card head does not overlap
- [x] 2.4 Run `pnpm exec vitest run packages/client/ui-plugin-manager/tests/touch-styles.client.spec.ts`; verify it passes without a new hover rule, then check `git diff --stat` shows only the component, CSS, tests, and READMEs
- [x] 2.5 Confirm `manager-store.ts`, `ConfirmDialog`, and `locales.ts` are untouched: the card calls the existing `props.uninstall` and the store still owns the confirmation; verify by reviewing the diff

## 3. Documentation

- [x] 3.1 Update the installed-list paragraph in `packages/client/ui-plugin-manager/README.md` to say that each removable installed card offers **Uninstall** below its switch, that installation-carried bundles have none, and that the detail page keeps uninstall and update; verify the wording matches the implementation
- [x] 3.2 Make the matching change in `packages/client/ui-plugin-manager/README.zh.md`; verify the Chinese text describes the same placement and exclusions

## 4. Verification and delivery

- [x] 4.1 Run `pnpm exec vitest run packages/client/ui-plugin-manager/tests/components.client.spec.tsx packages/client/ui-plugin-manager/tests/manager-store.client.spec.ts packages/client/ui-plugin-manager/tests/touch-styles.client.spec.ts` and `pnpm typecheck`; verify all pass
- [x] 4.2 Build the client bundle with `pnpm run build:lib:client` and the runtime used by the desktop installer with `pnpm run build`; verify both exit successfully
- [ ] 4.3 Import the new runtime into the desktop app and, on a profile where reinstalling is safe, verify each removable installed row shows 卸载 below its switch, clicking it opens the confirmation naming that bundle, Cancel keeps the row, and Confirm removes it and refreshes the list
- [ ] 4.4 Verify no card shows an update control, the detail page still offers update when available, official and protected rows show no uninstall, and a busy row disables the button; check the card at 320px width and with a long package name
- [ ] 4.5 After checking off the tasks, run `$env:DOTNET_EnableDiagnostics='0'; openspec validate "2026-11-28-plugin-list-uninstall" --strict` and `openspec status --change "2026-11-28-plugin-list-uninstall"`; verify validation passes and all four artifacts are done
