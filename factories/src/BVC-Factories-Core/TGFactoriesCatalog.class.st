Class {
	#name : 'TGFactoriesCatalog',
	#superclass : 'CCraftingCatalog',
	#category : 'BVC-Factories-Core',
	#package : 'BVC-Factories-Core'
}

{ #category : 'initialization' }
TGFactoriesCatalog class >> initialize [
	self install
]

{ #category : 'definitions' }
TGFactoriesCatalog class >> machines [
	^ {self machine: 'Finisher' label: 'Finisher' operations: #('Refine' 'Polish') queue: 8 recipes: {self refineGranite. self polishGranite}}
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
TGFactoriesCatalog class >> refineGranite [
	^ self recipe: 'RefineGranite' revision: 2 operation: 'Refine'
		effect: 'The saw squares each block, trims rough edges and washes away stone dust.'
		product: 'RefinedGraniteBlock' label: 'Refined Granite Block' levels: {
			self level: 'Single' output: 1 seconds: 12 energy: 100 wear: 50 abrasive: 10 inputs: #(('GraniteBlock' 'Rough Granite Block' 1)).
			self level: 'Bulk' output: 10 seconds: 120 energy: 950 wear: 480 abrasive: 96 inputs: #(('GraniteBlock' 'Rough Granite Block' 10)).
			self level: 'Mass' output: 100 seconds: 1200 energy: 9000 wear: 4600 abrasive: 920 inputs: #(('GraniteBlock' 'Rough Granite Block' 100))}
]
