Class {
	#name : 'TGFactoriesTest',
	#superclass : 'CIStorageGatewayTest',
	#category : 'BVC-Factories-Tests-Core',
	#package : 'BVC-Factories-Tests-Core'
}

{ #category : 'manufacturing' }
TGFactoriesTest >> checkFinisherBatch: quantity usage: totals [
	| bin store act source count time |
	service starterBuildingStockForVerifiedUser: 'host'.
	bin := #('host' 'world' 'mill').
	store := service instVarNamed: 'readStore'.
	time := 1000.
	act := [:verb :id :expected :amount :deposit |
		self finisher cycleAt: bin request: {verb. 'mill'. id. expected. amount. deposit} player: 'host' time: time ].
	source := 'architect-starter-granite'.
	count := 100.
	self assert: (act valueWithArguments: {'intent'. source. count. 101. true}) isNil.
	#('RefinedGraniteBlock' 'PolishedGraniteBlock') do: [:product |
		| loaded id running ready |
		loaded := act valueWithArguments: {'intent'. source. count. quantity. true}.
		self assert: loaded first count equals: quantity.
		id := loaded first itemIdentifier.
		self assert: (act valueWithArguments: {'activate'. id. quantity. 1. false}) isNil.
		running := act valueWithArguments: {'activate'. id. quantity. quantity. false}.
		self assert: running fourth equals: 12 * quantity.
		self restart.
		store := service instVarNamed: 'readStore'.
		time := time + running fourth.
		self assert: (self finisher cycleAt: bin time: time - 1) second equals: 'running'.
		ready := self finisher cycleAt: bin time: time.
		self assert: ready first definitionIdentifier equals: product.
		self assert: ready first count equals: quantity.
		source := ready first itemIdentifier.
		count := quantity.
		self restart.
		store := service instVarNamed: 'readStore'.
		self assert: (self finisher cycleAt: bin time: time) first itemIdentifier equals: source.
		self assert: (act valueWithArguments: {'intent'. source. count. 1. false}) isNil.
		self assert: (act valueWithArguments: {'intent'. source. count. quantity. false}) isEmpty ].
	self assert: ((store instVarNamed: 'storageByOwner') at: (bin copyWith: #finisherUsage)) equals: totals
]

{ #category : 'accessing' }
TGFactoriesTest >> finisher [
	^ TGFactoriesCatalog device: 'Finisher' in: (service instVarNamed: 'readStore')
]

{ #category : 'tests' }
TGFactoriesTest >> testEachProcessorNeedsHandlingAndServices [
	| assembly |
	assembly := CCraftingAssembly
		parts: #((first (processor power control) (0 0 0)) (table (handling) (1 0 0))
			(second (processor) (3 0 0)))
		cables: #((power first second) (control first second))
		requiresPower: true.
	self assert: assembly issues equals: #((missingConnection handling second))
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testFinisherBulk [
	self checkFinisherBatch: 10 usage: #(2100 865 193)
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testFinisherMass [
	self checkFinisherBatch: 100 usage: #(20100 8320 1860)
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testFinisherQueueCapacity [
	| store bin start |
	service starterBuildingStockForVerifiedUser: 'host'.
	bin := #('host' 'world' 'mill').
	store := service instVarNamed: 'readStore'.
	start := [self finisher cycleAt: bin request: #('activate' 'mill' 'RefineGranite.v2' 0 1 false) player: 'host' time: 1000].
	self assert: (self finisher cycleQueueCapacityAt: bin) equals: 8.
	9 timesRepeat: [self assert: start value notNil].
	self assert: start value isNil.
	self assert: (STONJSON fromString: (self finisher cycleReplyFor: (self finisher cycleAt: bin time: 1001) at: bin) first utf8Decoded) first last second size equals: 8.
	self assert: (self finisher raiseCycleQueueBonusAt: bin to: 1).
	self deny: (self finisher raiseCycleQueueBonusAt: bin to: 1).
	self restart.
	store := service instVarNamed: 'readStore'.
	self assert: (self finisher cycleDetailsAt: bin) third equals: 9.
	self assert: (self finisher cycleQueueCapacityAt: #('host' 'world' 'other')) equals: 8.
	self assert: start value notNil.
	self assert: start value isNil.
	self assert: (self finisher cycleDetailsAt: bin) second size equals: 9.
	self assert: ((store allRowsForOwner: 'host') detect: [:i| i itemIdentifier = 'architect-starter-granite']) count equals: 90
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testFinisherStockAndOrders [
	| bin store command first queue id |
	service starterBuildingStockForVerifiedUser: 'host'.
	bin := #('host' 'world' 'mill').
	store := service instVarNamed: 'readStore'.
	command := [:verb :item :expected :quantity :deposit |
		self finisher cycleAt: bin request: {verb. 'mill'. item. expected. quantity. deposit} player: 'host' time: 1000 ].
	command valueWithArguments: {'intent'. 'architect-starter-granite'. 100. 1. true}.
	self assert: (command valueWithArguments: {'activate'. 'RefineGranite.v2'. 0. 10. false}) isNil.
	first := command valueWithArguments: {'activate'. 'RefineGranite.v2'. 1. 10. false}.
	self assert: first first count equals: 10.
	self assert: (command valueWithArguments: {'activate'. 'RefineGranite.v2'. 0. 100. false}) isNil.
	command valueWithArguments: {'activate'. 'RefineGranite.v2'. 0. 1. false}.
	command valueWithArguments: {'activate'. 'RefineGranite.v2'. 0. 10. false}.
	queue := (self finisher cycleDetailsAt: bin) second.
	self assert: queue size equals: 2.
	command valueWithArguments: {'activate'. 'first:' , queue last first. 0. 1. false}.
	self restart.
	store := service instVarNamed: 'readStore'.
	self assert: ((store allRowsForOwner: 'host') detect: [:i| i itemIdentifier = 'architect-starter-granite']) count equals: 79.
	id := (self finisher cycleAt: bin time: 1200) first itemIdentifier.
	first := self finisher cycleAt: bin request: {'intent'. 'mill'. id. 10. 10. false} player: 'host' time: 1200.
	self assert: first second equals: 'running'.
	self assert: first first itemIdentifier equals: queue last first.
	self assert: (self finisher cycleDetailsAt: bin) second size equals: 1
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testFinisherTwoPasses [
	| lease open root action page id bin first clock |
	open := [ (STONJSON fromString: (self send: 118 fields: #('world') as: 'host') first utf8Decoded) third ].
	lease := open value.
	root := '{"format":7,"devices":{"mill":{"definition":"Finisher","owner":"host","capacity":1,"globalAccess":1,"grants":{}}}}'.
	self assert: (self send: 119 fields: {'world'.lease.0.'12345678123456781234567812345678'.root} as: 'host') second equals: 0.
	service starterBuildingStockForVerifiedUser: 'host'.
	action := [:actor :verb :item :count :deposit |
		| ticket |
		ticket := self send: 123 fields: {verb.'mill'.item.count.1.deposit} as: actor.
		self assert: ticket second equals: 0.
		(self send: 123 fields: {(verb = 'activate' ifTrue: ['start'] ifFalse: ['move']).'world'.lease.'mill'.actor.ticket first utf8Decoded} as: 'host') second ].
	page := [STONJSON fromString: (self send: 123 fields: {'list'.'world'.lease.'mill'} as: 'host') first utf8Decoded].
	bin := #('host' 'world' 'mill').
	clock := [self finisher cycleAt: bin time: DateAndTime now asSeconds + 60].
	self assert: (action valueWithArguments: {'host'. 'intent'. 'architect-starter-sandstone'. 1000. true}) equals: 409.
	self assert: (action valueWithArguments: {'host'. 'intent'. 'architect-starter-granite'. 100. true}) equals: 0.
	self assert: page value first sixth equals: 'loaded'.
	id := page value first first.
	self assert: (action valueWithArguments: {'guest'. 'activate'. id. 1. false}) equals: 403.
	self assert: (action valueWithArguments: {'host'. 'activate'. id. 1. false}) equals: 0.
	self assert: (action valueWithArguments: {'host'. 'activate'. id. 1. false}) equals: 409.
	self assert: (action valueWithArguments: {'host'. 'intent'. id. 1. false}) equals: 409.
	self restart.
	lease := open value.
	first := clock value first.
	self assert: first definitionIdentifier equals: 'RefinedGraniteBlock'.
	self assert: page value first first equals: first itemIdentifier.
	self assert: (action valueWithArguments: {'host'. 'activate'. first itemIdentifier. 1. false}) equals: 409.
	self assert: (action valueWithArguments: {'host'. 'intent'. first itemIdentifier. 1. false}) equals: 0.
	self assert: page value isEmpty.
	self assert: (action valueWithArguments: {'host'. 'intent'. first itemIdentifier. 1. true}) equals: 0.
	id := page value first first.
	self assert: (action valueWithArguments: {'host'. 'activate'. id. 1. false}) equals: 0.
	self assert: clock value first definitionIdentifier equals: 'PolishedGraniteBlock'.
	self restart.
	lease := open value.
	id := page value first first.
	self assert: (action valueWithArguments: {'host'. 'intent'. id. 1. false}) equals: 0.
	self assert: (action valueWithArguments: {'host'. 'intent'. id. 1. true}) equals: 409
]

{ #category : 'tests' }
TGFactoriesTest >> testHandlingRequiresProcessorFace [
	| layout |
	layout := [:cell :links | CCraftingAssembly
		parts: {#(bed (processor) (0 0 0)). #(panel (power control) (1 0 0)). {#table. #(handling). cell}}
		cables: links requiresPower: true].
	self assert: (layout value: #(0 0 1) value: #()) isOperational.
	#((1 1 0) (1 1 1) (2 0 0) (0 0 0)) do: [:cell |
		self deny: (layout value: cell value: #()) isOperational].
	self deny: (layout value: #(2 0 0) value: #((handling table bed))) isOperational.
	self deny: (layout value: #(0 0 1) value: #((handling table bed))) isOperational
]

{ #category : 'tests' }
TGFactoriesTest >> testIndependentMaterialHandling [
	| key now act feed product spare |
	service starterBuildingStockForVerifiedUser: 'host'.
	service starterBuildingStockForVerifiedUser: 'guest'.
	key := #('host' 'world' 'mill').
	now := 1000.
	act := [:actor :request | self finisher cycleAt: key request: request player: actor time: now].
	feed := [(self finisher cycleDetailsAt: key) first].
	self assert: self finisher assembly inputCapacity equals: 2.
	act value: 'host' value: #('activate' 'mill' 'RefineGranite.v2' 0 1 false).
	now := 1012.
	product := (self finisher cycleAt: key time: now) first itemIdentifier.
	self assert: (act value: 'guest' value: #('activate' 'mill' 'PolishGranite.v2' 1 1 false)) isNil.
	act value: 'host' value: {'intent'. 'mill'. product. 1. 1. false}.
	act value: 'guest' value: #('activate' 'mill' 'RefineGranite.v2' 0 1 false).
	act value: 'host' value: #('intent' 'mill' 'architect-starter-granite' 99 5 true).
	act value: 'host' value: {'intent'. 'mill'. product. 1. 1. true}.
	self assert: (feed value collect: #fourth) equals: #(5 1).
	self restart.
	now := 1030.
	product := (self finisher cycleAt: key time: now) first itemIdentifier.
	self assert: (feed value collect: #second) equals: #('GraniteBlock' 'RefinedGraniteBlock').
	act value: 'guest' value: #('activate' 'mill' 'PolishGranite.v2' 1 1 false).
	self assert: feed value size equals: 1.
	spare := feed value first first.
	now := 3000.
	self assert: (self finisher cycleAt: key time: now) first itemIdentifier equals: product.
	self assert: (self finisher cycleDetailsAt: key) second size equals: 1.
	act value: 'host' value: {'intent'. 'mill'. spare. 5. 2. false}.
	self assert: feed value first fourth equals: 3.
	self assert: (self finisher cycleAt: key time: now) second equals: 'ready'.
	self assert: (act value: 'guest' value: {'intent'. 'mill'. product. 1. 1. false}) second equals: 'running'.
	self assert: (act value: 'host' value: {'intent'. 'mill'. product. 1. 1. false}) isNil.
	self restart.
	self assert: (self finisher cycleAt: key time: 4000) first definitionIdentifier equals: 'PolishedGraniteBlock'.
	self assert: feed value first first equals: spare.
	self assert: feed value first fourth equals: 3
]

{ #category : 'tests' }
TGFactoriesTest >> testIntegratedAndPreassembledMachines [
	self assert: TGFactoriesCatalog workbenchAssembly isOperational.
	self assert: (TGFactoriesCatalog assemblyFor: 'Finisher') isOperational.
	self assert: (TGFactoriesTestCatalog assemblyFor: 'TrialMill') isOperational.
	self assert: (TGFactoriesCatalog assemblyFor: 'Missing') isNil.
	self deny: (CCraftingAssembly parts: #((bench (processor handling control) (0 0 0)))
		cables: #() requiresPower: true) isOperational
]

{ #category : 'tests' }
TGFactoriesTest >> testLegacyIdleStockMigration [
	| key store stock |
	key := #('host' 'world' 'mill').
	store := service instVarNamed: 'readStore'.
	stock := CIInventoryBuildingStackSummary stack: 'original' definition: 'GraniteBlock' name: 'Granite' count: 10.
	store saveAfter: [store deviceState at: key put: {stock}].
	2 timesRepeat: [
		self restart.
		self assert: (self finisher cycleAt: key time: 1000) second equals: 'loaded'.
		self assert: (self finisher cycleDetailsAt: key) first equals: #(('original' 'GraniteBlock' 'Granite' 10 'Input')).
		self assert: ((service instVarNamed: 'readStore') chestRowsAt: key) isEmpty ]
]

{ #category : 'tests' }
TGFactoriesTest >> testMachineRegistration [
	| catalog store trial original |
	catalog := TGFactoriesTestCatalog.
	store := service instVarNamed: 'readStore'.
	trial := catalog device: 'TrialMill' in: store.
	original := catalog device: 'Finisher' in: store.
	self assert: (trial cycleQueueCapacityAt: #('host' 'world' 'a')) equals: 3.
	self assert: (original cycleQueueCapacityAt: #('host' 'world' 'b')) equals: 8.
	self assert: catalog recipes equals: TGFactoriesCatalog recipes.
	self assert: (catalog device: 'Unknown' in: store) isNil.
	self assert: (catalog device: 'trialmill' in: store) isNil.
	self assert: (TGFactoriesCatalog machineNamed: 'TrialMill') isNil
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testManufacturingDefinitions [
	| machine recipe levels |
	machine := STONJSON fromString: (self send: 123 fields: #('machineDefinition' 'Finisher') as: 'guest') first utf8Decoded.
	self assert: (machine at: 'queueCapacity') equals: 8.
	self assert: (machine at: 'operations') equals: #('Refine' 'Polish').
	self assert: (machine at: 'recipes') size equals: 4.
	recipe := TGFactoriesCatalog offer: 'RefineGranite.v2' on: machine.
	levels := recipe at: 'levels'.
	self assert: (levels collect: [:each | each at: 'seconds']) equals: #(12 120 1200).
	self assert: (TGFactoriesCatalog offer: 'RefineGranite.v1' on: machine) isNil.
	self assert: (self send: 123 fields: #('machineDefinition' 'Unknown') as: 'host') second equals: 400.
	self should: [TGFactoriesCatalog machine: 'Test' label: 'Test' operations: #('Polish') queue: 1 recipes: {recipe}] raise: AssertionFailure.
	levels second at: 'output' put: 3.
	self should: [TGFactoriesCatalog validateRecipe: recipe] raise: AssertionFailure
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testManufacturingInputRatios [
	"An isolated fixture, not a playable recipe."
	| recipe level inventory storage |
	recipe := TGFactoriesCatalog refineGranite.
	level := TGFactoriesCatalog level: 'Bulk' output: 10 seconds: 60 energy: 70 wear: 5 abrasive: 0
		inputs: #(('Mix' 'Graded mix' 90) ('Binder' 'Binder' 2)).
	(recipe at: 'levels') at: 2 put: level.
	TGFactoriesCatalog validateRecipe: recipe.
	storage := Dictionary newFromPairs: #('Mix' 40 'Binder' 1).
	inventory := Dictionary newFromPairs: #('Mix' 52).
	self assert: (TGFactoriesCatalog allocationFor: level storage: storage inventory: inventory) isNil.
	inventory at: 'Binder' put: 1.
	self assert: (TGFactoriesCatalog allocationFor: level storage: storage inventory: inventory)
		equals: #(('Mix' 40 50) ('Binder' 1 1)).
	(level at: 'inputs') second at: 'id' put: 'Mix'.
	self should: [TGFactoriesCatalog validateRecipe: recipe] raise: AssertionFailure
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testMarbleTwoPasses [
	| lease open root action page id bin first clock |
	open := [ (STONJSON fromString: (self send: 118 fields: #('world') as: 'host') first utf8Decoded) third ].
	lease := open value.
	root := '{"format":7,"devices":{"mill":{"definition":"Finisher","owner":"host","capacity":1,"globalAccess":1,"grants":{}}}}'.
	self assert: (self send: 119 fields: {'world'.lease.0.'12345678123456781234567812345678'.root} as: 'host') second equals: 0.
	service starterBuildingStockForVerifiedUser: 'host'.
 (service instVarNamed: 'readStore') replaceRows: (service starterBuildingStacks , { CIInventoryBuildingStackSummary stack: 'test-marble' definition: 'MarbleBlock' name: 'Marble Block' count: 100 }) forOwner: 'host'.
	action := [:actor :verb :item :count :deposit |
		| ticket |
		ticket := self send: 123 fields: {verb.'mill'.item.count.1.deposit} as: actor.
		self assert: ticket second equals: 0.
		(self send: 123 fields: {(verb = 'activate' ifTrue: ['start'] ifFalse: ['move']).'world'.lease.'mill'.actor.ticket first utf8Decoded} as: 'host') second ].
	page := [STONJSON fromString: (self send: 123 fields: {'list'.'world'.lease.'mill'} as: 'host') first utf8Decoded].
	bin := #('host' 'world' 'mill').
	clock := [self finisher cycleAt: bin time: DateAndTime now asSeconds + 60].
	self assert: (action valueWithArguments: {'host'. 'intent'. 'architect-starter-sandstone'. 1000. true}) equals: 409.
	self assert: (action valueWithArguments: {'host'. 'intent'. 'test-marble'. 100. true}) equals: 0.
	self assert: page value first sixth equals: 'loaded'.
	id := page value first first.
	self assert: (action valueWithArguments: {'guest'. 'activate'. id. 1. false}) equals: 403.
	self assert: (action valueWithArguments: {'host'. 'activate'. id. 1. false}) equals: 0.
	self assert: (action valueWithArguments: {'host'. 'activate'. id. 1. false}) equals: 409.
	self assert: (action valueWithArguments: {'host'. 'intent'. id. 1. false}) equals: 409.
	self restart.
	lease := open value.
	first := clock value first.
	self assert: first definitionIdentifier equals: 'RefinedMarbleBlock'.
	self assert: page value first first equals: first itemIdentifier.
	self assert: (action valueWithArguments: {'host'. 'activate'. first itemIdentifier. 1. false}) equals: 409.
	self assert: (action valueWithArguments: {'host'. 'intent'. first itemIdentifier. 1. false}) equals: 0.
	self assert: page value isEmpty.
	self assert: (action valueWithArguments: {'host'. 'intent'. first itemIdentifier. 1. true}) equals: 0.
	id := page value first first.
	self assert: (action valueWithArguments: {'host'. 'activate'. id. 1. false}) equals: 0.
	self assert: clock value first definitionIdentifier equals: 'PolishedMarbleBlock'.
	self restart.
	lease := open value.
	id := page value first first.
	self assert: (action valueWithArguments: {'host'. 'intent'. id. 1. false}) equals: 0.
	self assert: (action valueWithArguments: {'host'. 'intent'. id. 1. true}) equals: 409
]

{ #category : 'tests' }
TGFactoriesTest >> testMissingAssemblyHoldsOrdersWithoutDebiting [
	| store bin unavailable start stock |
	service starterBuildingStockForVerifiedUser: 'host'.
	store := service instVarNamed: 'readStore'.
	bin := #('host' 'world' 'mill').
	unavailable := CCraftingMachine new on: store catalog: CCraftingCatalog
		definition: (TGFactoriesCatalog machineNamed: 'Finisher').
	start := [:device | device cycleAt: bin request: #('activate' 'mill' 'RefineGranite.v2' 0 1 false)
		player: 'host' time: 1000].
	stock := [(store allRowsForOwner: 'host') detect: [:row | row itemIdentifier = 'architect-starter-granite']].
	self assert: (start value: unavailable) isNil.
	self assert: stock value count equals: 100.
	2 timesRepeat: [self assert: (start value: self finisher) notNil].
	self assert: (unavailable cycleAt: bin time: 1012) second equals: 'ready'.
	self assert: (unavailable cycleAt: bin request: {'intent'. 'mill'. (store chestRowsAt: bin) first itemIdentifier. 1. 1. false}
		player: 'host' time: 1012) isEmpty.
	self assert: (unavailable cycleDetailsAt: bin) second size equals: 1.
	self assert: (self finisher cycleAt: bin time: 1020) second equals: 'running'.
	self assert: stock value count equals: 98
]

{ #category : 'tests' }
TGFactoriesTest >> testPowerAndControlTerminateAtProcessor [
	| layout |
	layout := [:drive :panel :links | CCraftingAssembly
		parts: {#(bed (processor) (0 0 0)). #(table (handling) (1 0 0)).
			{#drive. #(power). drive}. {#panel. #(control). panel}}
		cables: links requiresPower: true].
	self assert: (layout value: #(2 0 0) value: #(0 1 0) value: #((power drive bed))) isOperational.
	self assert: (layout value: #(0 1 0) value: #(0 3 0) value: #((control panel bed))) isOperational.
	self assert: (layout value: #(2 0 0) value: #(0 3 0) value: #((power drive bed) (control panel bed))) isOperational.
	self assert: (layout value: #(2 0 0) value: #(0 1 0) value: #()) issues
		equals: #((missingConnection power bed)).
	#(((power drive table)) ((power drive panel)) ((power panel bed)) ((control drive bed)) ((power unknown bed))) do: [:links |
		self deny: (layout value: #(2 0 0) value: #(0 1 0) value: links) isOperational].
	self deny: (layout value: #(0 1 0) value: #(0 3 0) value: #()) isOperational
]

{ #category : 'manufacturing' }
TGFactoriesTest >> testRecipeProficiency [
	| progress store bin start result |
	progress := [:user | STONJSON fromString: (self send: 123 fields: #('recipeProgress') as: user) first utf8Decoded].
	service starterBuildingStockForVerifiedUser: 'guest'.
	store := service instVarNamed: 'readStore'.
	bin := #('host' 'world' 'mill').
	start := [:n | self finisher cycleAt: bin request: {'activate'. 'mill'. 'RefineGranite.v2'. 0. n. false} player: 'guest' time: 1000].
	start value: 1.
	start value: 10.
	self assert: (progress value: 'guest') first equals: #('RefineGranite' 0 10 false).
	result := self finisher cycleAt: bin time: 1012.
	self assert: (progress value: 'guest') first equals: #('RefineGranite' 1 10 false).
	self finisher cycleAt: bin request: {'intent'. 'mill'. result first itemIdentifier. 1. 1. false} player: 'host' time: 1012.
	self restart.
	store := service instVarNamed: 'readStore'.
	2 timesRepeat: [self finisher cycleAt: bin time: 1132].
	self restart.
	self assert: (progress value: 'guest') first equals: #('RefineGranite' 11 10 true).
	self assert: (progress value: 'guest') second equals: #('PolishGranite' 0 10 false).
	self assert: (progress value: 'host') first equals: #('RefineGranite' 0 10 false)
]
