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
		spec package: 'ThatGame-Factories' with: [spec requires: #('CatalystCrafting')].
		spec package: 'ThatGame-Factories-Tests' with: [
			spec requires: #('ThatGame-Factories' 'CatalystInventory') ].
		spec group: 'Runtime' with: #('ThatGame-Factories').
		spec group: 'Development' with: #('Runtime' 'ThatGame-Factories-Tests').
		spec group: 'default' with: #('Runtime') ]
]
