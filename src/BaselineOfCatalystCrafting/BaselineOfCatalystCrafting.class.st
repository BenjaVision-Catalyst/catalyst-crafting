Class {
	#name : 'BaselineOfCatalystCrafting',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfCatalystCrafting',
	#package : 'BaselineOfCatalystCrafting'
}

{ #category : 'baseline' }
BaselineOfCatalystCrafting >> baseline: spec [
	<baseline>
	spec for: #common do: [
		spec baseline: 'CatalystInventory' with: [
			spec repository: 'github://BenjaVision-Catalyst/catalyst-inventory:main/src'.
			spec loads: #('Runtime') ].
		spec package: 'BVC-Crafting-Core' with: [spec requires: #('CatalystInventory')].
		spec group: 'Core' with: #('BVC-Crafting-Core').
		spec group: 'default' with: #('Core') ]
]
