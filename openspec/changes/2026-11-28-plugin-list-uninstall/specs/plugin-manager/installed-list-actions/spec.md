## Purpose

Exposes the bundle removal already available on a bundle's detail page from the installed-plugins list, so a person can remove what the Host allows without leaving the list, while the confirmation and Host behavior remain the single removal path.

## ADDED Requirements

### Requirement: Removable bundles expose uninstall on the installed list

When a listed bundle is removable and the Host reports no read-only reason, its installed-list card SHALL offer an uninstall control below the enable switch. Activating the control SHALL ask the existing uninstall confirmation for that bundle; only confirming SHALL request removal. Cancelling SHALL leave the bundle installed and selected.

#### Scenario: Removable row offers uninstall

- **WHEN** a listed bundle is removable and has no Host read-only reason
- **THEN** its card shows an uninstall control below the enable switch, named for that bundle

#### Scenario: Selected bundle without a dependency

- **WHEN** a listed bundle is selected but neither the profile nor the installation holds it, and it is removable
- **THEN** its card offers the uninstall control
- **AND** removing it only removes the profile selection

#### Scenario: Confirmation before removal

- **WHEN** the uninstall control is activated
- **THEN** the existing confirmation names the bundle and describes removal
- **AND** no removal request is sent before the confirmation is accepted

#### Scenario: Cancel keeps the bundle

- **WHEN** the confirmation is cancelled
- **THEN** the card remains in the list
- **AND** no removal request is sent

#### Scenario: Confirm removes the bundle

- **WHEN** the confirmation is accepted
- **THEN** the existing removal request runs
- **AND** the list reflects the result when the removal settles

### Requirement: Bundles the Host cannot remove offer no list uninstall

The installed-list card SHALL NOT show uninstall for a bundle the Host cannot remove, including an installation-carried optional bundle and a bundle with a read-only reason. The switch, status tags, and detail-page behavior SHALL remain unchanged.

#### Scenario: Installation-carried bundle

- **WHEN** a listed optional bundle is installation-carried and not removable
- **THEN** its card shows the switch but no uninstall control
- **AND** its detail page follows the existing behavior

#### Scenario: Read-only bundle

- **WHEN** a listed bundle reports a Host read-only reason
- **THEN** its card shows no uninstall control even when the bundle is otherwise removable

#### Scenario: Detail page unchanged

- **WHEN** a bundle is opened from the list
- **THEN** its detail page keeps the existing uninstall and update actions

### Requirement: List uninstall waits for pending bundle work

While the bundle has a pending management action, its list uninstall control SHALL be disabled. It SHALL become enabled after the pending action settles and the bundle is still removable and not read-only.

#### Scenario: Pending action disables the control

- **WHEN** the bundle has a pending enable, disable, update, or install action
- **THEN** its uninstall control is disabled
- **AND** activating it cannot start removal

#### Scenario: Settled action restores the control

- **WHEN** the pending action settles and the bundle is still removable and not read-only
- **THEN** the uninstall control is enabled again

### Requirement: List uninstall reuses the detail-page removal semantics

The list control SHALL use the same confirmation, removal request, inventory refresh, and success, restart, and failure notices as the detail-page uninstall. It SHALL use the existing localized uninstall labels, expose an accessible name that names the bundle, and SHALL NOT open the bundle detail page when activated.

#### Scenario: Same notices as the detail page

- **WHEN** removal from the list succeeds, needs a restart, or fails
- **THEN** the page shows the same notice the detail-page uninstall produces

#### Scenario: Accessible control

- **WHEN** a person reaches the card by keyboard or a screen reader
- **THEN** the uninstall control is reachable and named for the bundle
- **AND** it is disabled while a pending action runs

#### Scenario: Activating the control does not navigate

- **WHEN** the uninstall control is activated
- **THEN** the list stays in place
- **AND** the bundle detail page does not open

#### Scenario: No new Host surface

- **WHEN** the list control starts removal
- **THEN** it uses the existing removal request
- **AND** no new Host operation is required

### Requirement: The installed list does not offer updates

The installed-list card SHALL NOT render an update action. A bundle's update SHALL remain on its detail page.

#### Scenario: Card has no update action

- **WHEN** a listed bundle has an update available
- **THEN** its card shows no update control
- **AND** opening its detail page still offers the update action under the existing conditions
