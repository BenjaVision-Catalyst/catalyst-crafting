Class {
	#name : 'TGFactoriesTestCatalog',
	#superclass : 'CCraftingCatalog',
	#category : 'BVC-Factories-Tests-Core',
	#package : 'BVC-Factories-Tests-Core'
}

{ #category : 'fixtures' }
TGFactoriesTestCatalog class >> duringIsolatedPlaytest: aBlock [
	"Only within the native lease with no other Inventory worker running."
	| previous |
	previous := CIStorageDeviceProvider current.
	self assert: previous == TGFactoriesCatalog.
	[ self install. ^ aBlock value ] ensure: [ previous install ]
]

{ #category : 'fixtures' }
TGFactoriesTestCatalog class >> machines [
	"Only installed by the isolated editor qualification."
	^ TGFactoriesCatalog machines copyWith: (self machine: 'TrialMill'
		label: 'Trial Mill' operations: #('Refine' 'Polish') queue: 3
		recipes: {TGFactoriesCatalog refineGranite. TGFactoriesCatalog polishGranite})
]
