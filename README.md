# Catalyst Crafting

Load `BaselineOfCatalystCrafting` from `src` with the Core group for machine
definitions, recipe validation, allocation, queues and settlement. Inventory
provides the storage service, device interface and snapshot transaction.
Crafting does not open a socket or maintain a second inventory.

## ThatGame Factories

Load `BaselineOfThatGameFactories` from `factories/src` after the base.
Runtime installs the game catalog. Development also loads the Inventory
Connect test fixture and `TGFactoriesTest`. bvc uses the local checkout for
both baselines. Keep GT open while exporting changes through GT MCP.

Start with `TGFactoriesCatalog class>>machines`. Its Finisher offers
RefineGranite and PolishGranite in Single, Bulk and Mass levels.
Keep progression IDs stable and version changed offers. Accepted work
retains its quoted inputs, product and usage across restarts.

The Unreal companion is [Catalyst Crafting](https://github.com/BenjaVision-Catalyst/catalyst-crafting-ue-plugin).
Its nested ThatGameFactories plugin supplies the ACF machine assembly.
