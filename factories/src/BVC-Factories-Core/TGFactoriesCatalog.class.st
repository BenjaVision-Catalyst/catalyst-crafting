Class {
	#name : 'TGFactoriesCatalog',
	#superclass : 'CCraftingCatalog',
	#category : 'BVC-Factories-Core',
	#package : 'BVC-Factories-Core'
}

{ #category : 'assembly' }
TGFactoriesCatalog class >> assemblyFor: machineId [
	machineId = 'Finisher' ifTrue: [ ^ self finisherAssembly ].
	^ super assemblyFor: machineId
]

{ #category : 'assembly' }
TGFactoriesCatalog class >> finisherAssembly [
	"Existing Finisher kits arrive fully assembled. Local cells describe mounts, not mesh dimensions."
	^ CCraftingAssembly
		parts: #((bed (processor) (0 0 0))
			(table (handling) (1 0 0) 2)
			(drive (power) (-1 0 0))
			(panel (control) (0 0 1)))
		cables: #()
		requiresPower: true
]

{ #category : 'initialization' }
TGFactoriesCatalog class >> initialize [
	self install
]

{ #category : 'definitions' }
TGFactoriesCatalog class >> machines [
	^ {self machine: 'Finisher' label: 'Finisher' operations: #('Refine' 'Polish') queue: 8 recipes: {self refineGranite. self polishGranite. self refineMarble. self polishMarble}}
]

{ #category : 'definitions' }
TGFactoriesCatalog class >> polishGranite [
	^ self recipe: 'PolishGranite' revision: 2 operation: 'Polish'
		effect: 'Fine abrasive smooths the cut faces. Buffing brings out the grain and leaves a reflective finish.'
		product: 'PolishedGraniteBlock' label: 'Polished Granite Block' levels: {
			self level: 'Single' output: 1 seconds: 12 energy: 120 wear: 40 abrasive: 10 inputs: #(('RefinedGraniteBlock' 'Refined Granite Block' 1)).
			self level: 'Bulk' output: 10 seconds: 120 energy: 1150 wear: 385 abrasive: 97 inputs: #(('RefinedGraniteBlock' 'Refined Granite Block' 10)).
			self level: 'Mass' output: 100 seconds: 1200 energy: 11100 wear: 3720 abrasive: 940 inputs: #(('RefinedGraniteBlock' 'Refined Granite Block' 100))}
]

{ #category : 'definitions' }
TGFactoriesCatalog class >> polishMarble [
	^ self recipe: 'PolishMarble' revision: 2 operation: 'Polish'
		effect: 'Fine abrasive smooths the cut faces. Buffing brings out the grain and leaves a reflective finish.'
		product: 'PolishedMarbleBlock' label: 'Polished Marble Block' levels: {
			self level: 'Single' output: 1 seconds: 12 energy: 120 wear: 40 abrasive: 10 inputs: #(('RefinedMarbleBlock' 'Refined Marble Block' 1)).
			self level: 'Bulk' output: 10 seconds: 120 energy: 1150 wear: 385 abrasive: 97 inputs: #(('RefinedMarbleBlock' 'Refined Marble Block' 10)).
			self level: 'Mass' output: 100 seconds: 1200 energy: 11100 wear: 3720 abrasive: 940 inputs: #(('RefinedMarbleBlock' 'Refined Marble Block' 100))}
]

{ #category : 'definitions' }
TGFactoriesCatalog class >> refineGranite [
	^ self recipe: 'RefineGranite' revision: 2 operation: 'Refine'
		effect: 'The saw squares each block, trims rough edges and washes away stone dust.'
		product: 'RefinedGraniteBlock' label: 'Refined Granite Block' levels: {
			self level: 'Single' output: 1 seconds: 12 energy: 100 wear: 50 abrasive: 10 inputs: #(('GraniteBlock' 'Rough Granite Block' 1)).
			self level: 'Bulk' output: 10 seconds: 120 energy: 950 wear: 480 abrasive: 96 inputs: #(('GraniteBlock' 'Rough Granite Block' 10)).
			self level: 'Mass' output: 100 seconds: 1200 energy: 9000 wear: 4600 abrasive: 920 inputs: #(('GraniteBlock' 'Rough Granite Block' 100))}
]

{ #category : 'definitions' }
TGFactoriesCatalog class >> refineMarble [
	^ self recipe: 'RefineMarble' revision: 2 operation: 'Refine'
		effect: 'The saw squares each block, trims rough edges and washes away stone dust.'
		product: 'RefinedMarbleBlock' label: 'Refined Marble Block' levels: {
			self level: 'Single' output: 1 seconds: 12 energy: 100 wear: 50 abrasive: 10 inputs: #(('MarbleBlock' 'Rough Marble Block' 1)).
			self level: 'Bulk' output: 10 seconds: 120 energy: 950 wear: 480 abrasive: 96 inputs: #(('MarbleBlock' 'Rough Marble Block' 10)).
			self level: 'Mass' output: 100 seconds: 1200 energy: 9000 wear: 4600 abrasive: 920 inputs: #(('MarbleBlock' 'Rough Marble Block' 100))}
]

{ #category : 'assembly' }
TGFactoriesCatalog class >> workbenchAssembly [
	^ CCraftingAssembly
		parts: #((bench (processor handling control) (0 0 0)))
		cables: #()
		requiresPower: false
]
