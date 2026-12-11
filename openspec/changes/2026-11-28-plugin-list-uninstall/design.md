## Context

- `PackageCard` is the one card for installed and profile bundles (`packages/client/ui-plugin-manager/src/client/PluginManagerPage.tsx`). `CardHead` puts an `end` slot at the card's right, currently only `EnableSwitch`. `.cardEnd` is `position: relative; z-index: 1`, above `.cardOpen::after` — the stretched title button that opens the bundle's detail page.
- `PackageView` carries `removable` (a profile dependency, or a selection neither the profile nor the installation holds) and `readOnlyReason` (the Host refuses management). `EnableSwitch` already disables on `busy`, a read-only reason, and unenlivenable errors, and carries the reason as its title.
- `bundleBusy(state, name)` covers busy keys, a running update, and a pending or checking install for that bundle; `packageCard` already passes it as `busy`.
- `props.uninstall(name)` is the existing action: it stores the pending removal, sets `confirm: { action: 'uninstall', packageName }`, and the page renders the shared `ConfirmDialog`; confirming calls `removeBundle`, refreshes through `applied`, and produces the same success, restart, and failure notices as the detail page. The detail button is `variant="outline" size="sm" className={css.danger}` with the trash icon and `uninstallLabel`.
- `uninstall` and `uninstallLabel` already exist in all eight dictionaries, so no new locale key is needed.
- The implementation lives in `E:\workspace\deepseek-harness`; this desktop repository holds the OpenSpec plan, so tasks name files in that checkout.

## Goals / Non-Goals

**Goals:**

- Make removal reachable from each removable installed card, with the switch still the primary control.
- Put the control below the switch rather than beside it, so the card does not get wider.
- Reuse the existing confirmation, removal request, refresh, and notices.
- Hide the control where removal is impossible and disable it while the bundle is busy.
- Add no Host API, store action, or locale key.

**Non-Goals:**

- An update button on the list; updates remain on the detail page.
- Row-level uninstall (this removes the bundle, not one of its rows).
- Bulk selection, undo, or optimistic removal.
- New confirmation copy or a second removal path.
- Changing `removeBundle` or the official and installation-owned rules.

## Decisions

### D1. Stack the action below the switch in the card's end column

Keep `.cardEnd` as the inline row above the stretched title, and add a `.cardActions` wrapper inside it: `display: flex; flex-direction: column; align-items: flex-end; gap: 4px`. The switch stays first, the uninstall control second. The control is `Button variant="ghost" size="sm"` with `css.danger`, a 13px trash icon, the visible text `t('uninstall')`, and `aria-label={t('uninstallLabel', { name: title })}`.

The end column widens to the button's width (about 64px). The card head's content grows from the 48px artwork to 56px (24px switch + 4px gap + 28px button), so the row grows by 8px including its 8px insets. That is one compact control line; it does not overlap the artwork or the title.

Alternatives rejected: placing the control beside the switch (widens the end column and squeezes the title on narrow cards); an overflow menu (hides a primary action behind another click and adds a surface); an icon-only button (saves width but leaves a destructive action unlabeled).

### D2. Render only where removal is possible

The control renders when `pkg.removable && pkg.readOnlyReason === undefined`. Installation-carried and other official rows (`removable: false`) and read-only rows get no control. The detail page keeps its existing disabled uninstall button and its reason line, so the explanation is still one click away, and the switch's title names the read-only reason on the card itself. The list control is disabled only while `busy`.

Alternative rejected: render a disabled button with the reason as a title. A permanently dead control on every protected row adds noise without a path to fix it.

### D3. Reuse the store's uninstall action and confirmation

`PackageCard` takes `onUninstall: () => void`; `packageCard` passes `() => { props.uninstall(pkg.name) }`. No store change. The existing `ConfirmDialog` names the bundle, `confirm` runs the pending action only after acceptance, and `cancelConfirm` clears it. `removeBundle` refreshes through `applied`, so the row leaves when the refresh lands, and the notices are exactly the detail path's notices. No optimistic removal.

Alternative rejected: call `removeBundle` from the card. That would skip confirmation and duplicate the failure handling the store already owns.

### D4. Keep updates on the detail page

The detail update path removes the installed version before installing the offered one and has no confirmation of its own; the README also documents that an update removes the installed package first. A list update button would put that destructive step one click from the list. The card keeps the existing "Update available" tag, and its title still opens the detail page where update lives. No list update control is added.

### D5. Test through the page's existing action boundary

Component tests (`tests/components.client.spec.tsx`) render the page with a mocked `props.uninstall`, so they can cover the list entry without a real Host:

- the default `pkg()` is removable and shows the control;
- clicking it calls `actions.uninstall(name)` and leaves the list in place;
- `removable: false` and `readOnlyReason` hide it;
- `busy` disables it;
- the existing detail uninstall test and the official-bundle "no uninstall" test still pass.

The store's existing `uninstall`/`confirm` tests already cover the confirmation and `removeBundle`; the store is unchanged, so no new store test is needed. `touch-styles.client.spec.ts` needs no change: the new CSS has no `:hover` rule, and the shared `Button` owns its hover styling. No existing card test asserts an exact count of card buttons.

## Risks / Trade-offs

- [A destructive action is one step shallower] → Confirmation remains mandatory and names the bundle; there is no optimistic removal, and success, restart, and failure notices are unchanged.
- [The end column grows and can squeeze the title at 320px] → `.cardMain` already shrinks and the title truncates with an ellipsis; verify a long package name at the narrowest supported width. If it proves too tight, the fallback is an icon-only control on narrow cards, not a wider end column.
- [List and detail can diverge] → Both call the same `props.uninstall`; the card owns no removal code or local state.
- [A read-only bundle silently lacks the list action] → Its detail page keeps the disabled button and the reason, and the switch's title names it on the card. This is acceptable for list density.
- [The row grows by 8px] → Compare against neighboring official cards and the loading skeleton; the skeleton uses `.cardEnd` and `.skeletonActions`, not the new `.cardActions`, so it does not change.
- [Hover and touch behavior] → The control reuses `.danger` and the Button's own styles; no new page-level `:hover` rule is introduced, so the hover fence and press-state tests stay satisfied.

## Migration Plan

- Client-only change: ship it in a new DSH runtime, rebuild the client bundle, and rebuild the desktop installer or use Import Runtime in the desktop app.
- No Host API, profile, session, dependency, or data change; an older runtime simply lacks the list control.
- Rollback: revert the component and CSS change; no data migration is involved.
