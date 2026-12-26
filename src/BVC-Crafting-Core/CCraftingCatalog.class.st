Class {
	#name : 'CCraftingCatalog',
	#superclass : 'CIStorageDeviceProvider',
	#category : 'BVC-Crafting-Core',
	#package : 'BVC-Crafting-Core'
}

{ #category : 'definitions' }
CCraftingCatalog class >> allocationFor: level storage: stock inventory: pack [
	"Quote each ingredient independently. A shortfall rejects the entire bill."
	| bill |
	bill := OrderedCollection new.
	(level at: 'inputs') do: [:input |
		| id count stored carried |
		id := input at: 'id'.
		count := input at: 'count'.
		stored := count min: (stock at: id ifAbsent: [0]).
		carried := count - stored.
		(pack at: id ifAbsent: [0]) < carried ifTrue: [ ^ nil ].
		bill add: {id. stored. carried} ].
	^ bill asArray
]

{ #category : 'assembly' }
CCraftingCatalog class >> assemblyFor: machineId [
	"Unknown assembly plans cannot start work."
	^ nil
]

{ #category : 'definitions' }
CCraftingCatalog class >> cycleTerms: level [
	"Keep the original seven-field cycle snapshot readable across catalogue changes."
	^ {level at: 'name'. level at: 'output'. (level at: 'inputs') first at: 'count'.
		level at: 'seconds'. level at: 'energy'. level at: 'wear'. level at: 'abrasive'}
]

{ #category : 'accessing' }
CCraftingCatalog class >> device: id in: store [
	^ (self machineNamed: id) ifNotNil: [:definition |
		CCraftingMachine new on: store catalog: self definition: definition]
]

{ #category : 'definitions' }
CCraftingCatalog class >> level: levelName output: count seconds: duration energy: energy wear: wear abrasive: abrasive inputs: rows [
	"Inputs are whole units of a named material. Repeated IDs would double count stock."
	| inputs |
	inputs := rows collect: [:row |
		Dictionary newFromPairs: {'id'. row first. 'label'. row second. 'count'. row third}].
	^ Dictionary newFromPairs: {'name'. levelName. 'output'. count. 'seconds'. duration.
		'energy'. energy. 'wear'. wear. 'abrasive'. abrasive. 'inputs'. inputs}
]

{ #category : 'definitions' }
CCraftingCatalog class >> machine: id label: machineName operations: capabilities queue: slots recipes: recipes [
	| seen |
	seen := Set new.
	self assert: (id notEmpty and: [machineName notEmpty and: [slots isInteger and: [slots > 0]]]).
	self assert: recipes notEmpty.
	recipes do: [:recipe |
		self assert: (capabilities includes: (recipe at: 'operation')).
		self assert: (seen includes: (recipe at: 'id')) not.
		seen add: (recipe at: 'id').
		self validateRecipe: recipe ].
	^ Dictionary newFromPairs: {'schema'. 1. 'id'. id. 'label'. machineName. 'operations'. capabilities.
		'queueCapacity'. slots. 'recipes'. recipes}
]

{ #category : 'definitions' }
CCraftingCatalog class >> machineNamed: id [
	^ self machines detect: [:machine | (machine at: 'id') = id] ifNone: [nil]
]

{ #category : 'accessing' }
CCraftingCatalog class >> machines [
	^ self subclassResponsibility
]

{ #category : 'definitions' }
CCraftingCatalog class >> offer: token on: machine [
	^ (machine at: 'recipes') detect: [:recipe | (recipe at: 'offer') = token] ifNone: [nil]
]

{ #category : 'accessing' }
CCraftingCatalog class >> query: fields user: owner store: store [
	(fields isArray and: [fields size = 2 and: [fields first = 'machineDefinition']]) ifTrue: [
		^ (self machineNamed: fields second) ifNotNil: [:definition |
			{(STONJSON toString: definition) utf8Encoded. 0}] ].
	fields = #('recipeProgress') ifTrue: [
		^ {(STONJSON toString: ((CCraftingMachine new on: store catalog: self definition: nil)
			recipeProgressFor: owner)) utf8Encoded. 0} ].
	^ nil
]

{ #category : 'definitions' }
CCraftingCatalog class >> recipe: id revision: revision operation: operation effect: effect product: product label: productName levels: levels [
	^ Dictionary newFromPairs: {'id'. id. 'offer'. id , '.v' , revision asString.
		'operation'. operation. 'effect'. effect. 'product'. product. 'label'. productName.
		'proficiency'. 10. 'levels'. levels}
]

{ #category : 'definitions' }
CCraftingCatalog class >> recipes [
	"Each progression identity appears once, even when more than one machine supports it."
	| byId ordered |
	byId := Dictionary new.
	ordered := OrderedCollection new.
	self machines do: [:machine |
		(machine at: 'recipes') do: [:recipe |
			byId at: (recipe at: 'id') ifPresent: [:other | self assert: other = recipe]
				ifAbsent: [byId at: (recipe at: 'id') put: recipe. ordered add: recipe]]].
	^ ordered asArray
]

{ #category : 'definitions' }
CCraftingCatalog class >> validateRecipe: recipe [
	| levels |
	#('id' 'offer' 'label' 'operation' 'effect' 'product') do: [:key | self assert: (recipe at: key) notEmpty].
	self assert: ((recipe at: 'id') includes: $.) not.
	self assert: ((recipe at: 'offer') beginsWith: (recipe at: 'id') , '.v').
	levels := recipe at: 'levels'.
	self assert: (levels collect: [:level | level at: 'name']) = #('Single' 'Bulk' 'Mass').
	self assert: (levels collect: [:level | level at: 'output']) = #(1 10 100).
	levels do: [:level |
		| inputs ids |
		#('output' 'seconds' 'energy' 'wear' 'abrasive') do: [:field |
			| value |
			value := level at: field.
			self assert: (value isInteger and: [value between: 0 and: 2147483647]) ].
		self assert: (level at: 'seconds') > 0.
		inputs := level at: 'inputs'.
		ids := inputs collect: [:each | each at: 'id'].
		self assert: (ids notEmpty and: [ids asSet size = ids size]).
		inputs do: [:each |
			self assert: (each at: 'id') notEmpty.
			self assert: (each at: 'label') notEmpty.
			self assert: ((each at: 'count') isInteger and: [(each at: 'count') between: 1 and: 2147483647]) ] ]
]
