Class {
	#name : 'CCraftingAssembly',
	#superclass : 'Object',
	#instVars : [
		'parts',
		'cables',
		'requiresPower'
	],
	#category : 'BVC-Crafting-Core',
	#package : 'BVC-Crafting-Core'
}

{ #category : 'instance creation' }
CCraftingAssembly class >> parts: partRows cables: connections requiresPower: powered [
	"Rows are (partID roles localCell). Cables are (service sourceID processorID)."
	^ self new initializeParts: partRows cables: connections requiresPower: powered
]

{ #category : 'initialization' }
CCraftingAssembly >> initializeParts: partRows cables: connections requiresPower: powered [
	parts := Dictionary new.
	partRows do: [:row |
		self assert: (row size = 3 or: [row size = 4 and: [
			(row second includes: #handling) and: [row fourth isInteger and: [row fourth > 0]]]]).
		self assert: (parts includesKey: row first) not.
		self assert: (row second notEmpty and: [row second allSatisfy: [:role |
			#(processor handling control power) includes: role]]).
		self assert: (row third size = 3 and: [row third allSatisfy: #isInteger]).
		parts at: row first put: {row second copy. row third copy. row at: 4 ifAbsent: [1]} ].
	cables := connections collect: #copy.
	requiresPower := powered
]

{ #category : 'assembly' }
CCraftingAssembly >> inputCapacity [
	"Each handling part contributes input slots to the machine. Integrated parts default to one."
	^ (self partsFor: #handling) inject: 0 into: [:total :id | total + (parts at: id) third]
]

{ #category : 'assembly' }
CCraftingAssembly >> isOperational [
	^ self issues isEmpty
]

{ #category : 'assembly' }
CCraftingAssembly >> issues [
	| faults processors required |
	faults := OrderedCollection new.
	processors := self partsFor: #processor.
	processors ifEmpty: [faults add: #(missing processor)].
	(parts values collect: #second) asSet size = parts size
		ifFalse: [faults add: #(overlap)].
	cables do: [:link |
		(self validCable: link) ifFalse: [faults add: {#invalidCable. link copy}]].
	required := requiresPower ifTrue: [#(handling control power)] ifFalse: [#(handling control)].
	processors do: [:processor |
		required do: [:role |
			(self supplies: role to: processor) ifFalse: [
				faults add: {#missingConnection. role. processor}]]].
	(self partsFor: #handling) do: [:part |
		(processors anySatisfy: [:id | self touches: part processor: id])
			ifFalse: [faults add: {#detachedHandling. part}]].
	^ faults asArray
]

{ #category : 'assembly' }
CCraftingAssembly >> partsFor: role [
	^ parts keys select: [:id | ((parts at: id) first includes: role)]
]

{ #category : 'assembly' }
CCraftingAssembly >> supplies: role to: processor [
	^ (self partsFor: role) anySatisfy: [:source |
		(self touches: source processor: processor) or: [
			role ~= #handling and: [cables includes: {role. source. processor}]]]
]

{ #category : 'assembly' }
CCraftingAssembly >> touches: aPart processor: processor [
	"Logical mounting cells within one assembly. A combined part serves itself."
	| from to |
	aPart = processor ifTrue: [ ^ true ].
	from := (parts at: aPart) second.
	to := (parts at: processor) second.
	^ ((1 to: 3) inject: 0 into: [:total :axis | total + ((from at: axis) - (to at: axis)) abs]) = 1
]

{ #category : 'assembly' }
CCraftingAssembly >> validCable: link [
	^ link size = 3 and: [
		(#(power control) includes: link first) and: [
		link second ~= link third and: [
		((self partsFor: link first) includes: link second) and: [
		(self partsFor: #processor) includes: link third]]]]
]
