Class {
	#name : 'BaselineOfThatGameFactories',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfThatGameFactories',
	#package : 'BaselineOfThatGameFactories'
}

{ #category : 'baseline' }
BaselineOfThatGameFactories >> baseline: spec [
	<baseline>
	spec for: #common do: [
		spec baseline: 'CatalystCrafting' with: [
			spec repository: 'github://BenjaVision-Catalyst/catalyst-crafting:main/src'.
			spec loads: #('Core') ].
		spec baseline: 'CatalystInventory' with: [
			spec repository: 'github://BenjaVision-Catalyst/catalyst-inventory:main/src'.
			spec loads: #('ConnectTests') ].
		spec package: 'BVC-Factories-Core' with: [spec requires: #('CatalystCrafting')].
		spec package: 'BVC-Factories-Tests-Core' with: [
			spec requires: #('BVC-Factories-Core' 'CatalystInventory') ].
		spec group: 'Runtime' with: #('BVC-Factories-Core').
		spec group: 'Development' with: #('Runtime' 'BVC-Factories-Tests-Core').
		spec group: 'default' with: #('Runtime') ]
]
