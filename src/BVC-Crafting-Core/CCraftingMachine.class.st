Class {
	#name : 'CCraftingMachine',
	#superclass : 'Object',
	#instVars : [
		'store',
		'catalog',
		'machine'
	],
	#category : 'BVC-Crafting-Core',
	#package : 'BVC-Crafting-Core'
}

{ #category : 'manufacturing' }
CCraftingMachine >> acceptsInput: item [
	^ (item isKindOf: CIInventoryBuildingStackSummary) and: [
		(machine at: 'recipes') anySatisfy: [:recipe |
			(recipe at: 'levels') anySatisfy: [:level |
				(level at: 'inputs') anySatisfy: [:input | (input at: 'id') = item definitionIdentifier]]]]
]

{ #category : 'manufacturing' }
CCraftingMachine >> advanceCycleAt: key time: now [
	"Called without an active job. Migrate pre-compartment idle stock once. A started job exclusively reserves the output tray."
	| queue feed legacy |
	legacy := store chestRowsAt: key.
	legacy ifNotEmpty: [
		feed := key copyWith: #feed.
		store saveAfter: [
			store deviceState at: feed put: legacy , (store chestRowsAt: feed).
			store deviceState removeKey: key ] ].
	queue := store chestRowsAt: (key copyWith: #orders).
	(queue notEmpty and: [self isOperational]) ifTrue: [
		store saveAfter: [
			store deviceState at: (key copyWith: #orders) put: queue allButFirst.
			self startCycle: queue first at: key time: now ] ]
]

{ #category : 'accessing' }
CCraftingMachine >> applyAt: key request: request player: player time: now [
	^ self cycleReplyFor: (self cycleAt: key request: request player: player time: now) at: key
]

{ #category : 'assembly' }
CCraftingMachine >> assembly [
	^ catalog assemblyFor: (machine at: 'id')
]

{ #category : 'manufacturing' }
CCraftingMachine >> buildingRows: rows reserving: bill column: index [
	| remaining |
	remaining := Dictionary new.
	bill do: [:entry | remaining at: entry first put: (entry at: index)].
	^ rows collect: [:row |
		| need |
		need := (row isKindOf: CIInventoryBuildingStackSummary)
			ifTrue: [remaining at: row definitionIdentifier ifAbsent: [0]] ifFalse: [0].
		need > 0
			ifTrue: [ | take |
				take := need min: row count.
				remaining at: row definitionIdentifier put: need - take.
				row copy initializeCount: row count - take ]
			ifFalse: [row] ]
]

{ #category : 'manufacturing' }
CCraftingMachine >> buildingTotalsIn: rows [
	| totals |
	totals := Dictionary new.
	rows do: [:row |
		(row isKindOf: CIInventoryBuildingStackSummary) ifTrue: [
			totals at: row definitionIdentifier put:
				(totals at: row definitionIdentifier ifAbsent: [0]) + row count]].
	^ totals
]

{ #category : 'manufacturing' }
CCraftingMachine >> creditRecipe: version outputs: quantity to: player [
	"Only inside the settlement snapshot, never on collection or replay."
	| key |
	key := {#recipeOutputs. player. (version copyUpTo: $.)}.
	store deviceState at: key put: (store deviceState at: key ifAbsent: [0]) + quantity
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleAt: key request: request player: player time: now [
	| state item amount feed output slots |
	(request first = 'activate' and: [self isOperational not]) ifTrue: [ ^ nil ].
	state := self cycleAt: key time: now.
	amount := request fifth.
	(amount isInteger and: [amount > 0]) ifFalse: [ ^ nil ].
	request first = 'activate' ifTrue: [
		((request third beginsWith: 'first:') or: [(catalog offer: request third on: machine) notNil]) ifTrue: [
			^ self cycleOrderAt: key request: request player: player state: state time: now ].
		(request sixth or: [state isEmpty or: [state second ~= 'loaded']]) ifTrue: [ ^ nil ].
		item := state first.
		(item itemIdentifier = request third and: [item count = request fourth and: [amount = item count]]) ifFalse: [ ^ nil ].
		^ self cycleOrderAt: key request: {'activate'. request second. state third. amount. state fifth second. false}
			player: player state: state time: now ].
	request first = 'intent' ifFalse: [ ^ nil ].
	feed := key copyWith: #feed.
	output := request sixth not and: [state notEmpty and: [
		state second = 'ready' and: [state first itemIdentifier = request third]]].
	output
		ifTrue: [amount = state first count ifFalse: [ ^ nil ]. slots := 1]
		ifFalse: [
			slots := self assembly ifNil: [0] ifNotNil: [:layout | layout inputCapacity].
			request sixth ifTrue: [
				item := (store allRowsForOwner: player) detect: [:row | row itemIdentifier = request third] ifNone: [ ^ nil ].
				(self acceptsInput: item) ifFalse: [ ^ nil ] ] ].
	(store moveChestItem: request third expected: request fourth amount: amount depositing: request sixth
		player: player key: (output ifTrue: [key] ifFalse: [feed]) capacity: slots
		whenEmpty: [output ifTrue: [store deviceState removeKey: (key copyWith: #finisher)]]) ifNil: [ ^ nil ].
	^ self cycleAt: key time: now
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleAt: key time: now [
	"Settle product and usage together under the service lock. Pre-level jobs have no usage quote."
	| bin jobKey job input recipe output level usageKey usage |
	jobKey := key copyWith: #finisher.
	(store deviceState includesKey: jobKey) ifFalse: [
		self advanceCycleAt: key time: now ].
	job := store deviceState at: jobKey ifAbsent: [nil].
	job ifNil: [
		bin := store chestRowsAt: (key copyWith: #feed).
		bin isEmpty ifTrue: [ ^ #() ].
		input := bin first.
		recipe := self cycleRecipeFor: input definitionIdentifier.
		level := self resourceLevelFor: recipe input: input count.
		level ifNil: [ ^ {input. 'stock'. (recipe ifNil: [''] ifNotNil: [recipe first]). 0. #('Stock' 0 0 0 0 0 0)} ].
		^ {input. 'loaded'. recipe first. level fourth. level} ].
	input := (store chestRowsAt: key) first.
	job first = input itemIdentifier ifFalse: [self error: 'Cycle workpiece mismatch'].
	level := job size >= 6 ifTrue: [job sixth] ifFalse: [#('Single' 1 1 12 0 0 0)].
	job second > now ifTrue: [ ^ {input. 'running'. job third. job second - now. level} ].
	job second = 0 ifTrue: [ ^ {input. 'ready'. job third. 0. level} ].
	output := CIInventoryBuildingStackSummary stack: UUID new asString definition: job fourth name: job fifth count: level second.
	usageKey := key copyWith: #finisherUsage.
	usage := store deviceState at: usageKey ifAbsent: [#(0 0 0)].
	store saveAfter: [
		store deviceState at: key put: {output}.
		(job size >= 7 and: [job seventh notNil]) ifTrue: [
			self creditRecipe: job third outputs: level second to: job seventh ].
		store deviceState at: usageKey put: ((1 to: 3) collect: [:index | (usage at: index) + (level at: index + 4)]).
		store deviceState at: jobKey put: {output itemIdentifier. 0. job third. job fourth. job fifth. level} ].
	^ {output. 'ready'. job third. 0. level}
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleDetailsAt: key [
	| feed queue |
	feed := store chestRowsAt: (key copyWith: #feed).
	queue := store chestRowsAt: (key copyWith: #orders).
	^ {feed collect: [:row | {row itemIdentifier. row definitionIdentifier. row displayName. row count. 'Input'}].
		queue collect: [:order | {order first itemIdentifier. order second. order fifth copy}].
		self cycleQueueCapacityAt: key}
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleOrderAt: key request: request player: player state: state time: now [
	"Use the installed machine's exact offer. Keep the pinned bill alongside the workpiece."
	| recipe level busy feed queue pack reserve order bill input terms |
	request sixth ifTrue: [ ^ nil ].
	queue := store chestRowsAt: (key copyWith: #orders).
	(request third beginsWith: 'first:') ifTrue: [
		| selected |
		selected := queue detect: [:each | each first itemIdentifier = (request third allButFirst: 6)] ifNone: [ ^ nil ].
		store saveAfter: [store deviceState at: (key copyWith: #orders) put: {selected} , (queue copyWithout: selected)].
		^ state ].
	recipe := catalog offer: request third on: machine.
	recipe ifNil: [ ^ nil ].
	level := (recipe at: 'levels') detect: [:each | (each at: 'output') = request fifth] ifNone: [ ^ nil ].
	terms := catalog cycleTerms: level.
	(CIInventoryBuildingStackSummary stack: 'capacity' definition: (recipe at: 'product') name: (recipe at: 'label') count: 1) stackLimit < terms second ifTrue: [ ^ nil ].
	busy := state notEmpty and: [(#('stock' 'loaded') includes: state second) not].
	queue size >= (self cycleQueueCapacityAt: key) ifTrue: [ ^ nil ].
	feed := store chestRowsAt: (key copyWith: #feed).
	pack := store allRowsForOwner: player.
	bill := catalog allocationFor: level storage: (self buildingTotalsIn: feed) inventory: (self buildingTotalsIn: pack).
	(bill isNil or: [(bill inject: 0 into: [:sum :entry | sum + entry second]) ~= request fourth]) ifTrue: [ ^ nil ].
	pack := self buildingRows: pack reserving: bill column: 3.
	feed := (self buildingRows: feed reserving: bill column: 2) reject: [:row | row count = 0].
	input := (level at: 'inputs') first.
	reserve := CIInventoryBuildingStackSummary stack: UUID new asString definition: (input at: 'id')
		name: (input at: 'label') count: terms third.
	order := {reserve. recipe at: 'offer'. recipe at: 'product'. recipe at: 'label'. terms. player. bill}.
	store saveAfter: [

		store stageRows: pack asArray forOwner: player.
		store deviceState at: (key copyWith: #feed) put: feed.
		busy ifTrue: [store deviceState at: (key copyWith: #orders) put: (queue copyWith: order)]
			ifFalse: [self startCycle: order at: key time: now] ].
	^ self cycleAt: key time: now
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleQueueCapacityAt: key [
	"Waiting positions only. The active work bay and output tray never consume queue slots."
	| base |
	base := machine at: 'queueCapacity'.
	^ base + (store deviceState at: (key copyWith: #queueBonus) ifAbsent: [0])
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleRecipeFor: definition [
	"Only infer a recipe for the original single-material tray when the input is unambiguous."
	| matches recipe |
	matches := (machine at: 'recipes') select: [:candidate |
		(candidate at: 'levels') allSatisfy: [:level |
			| inputs |
			inputs := level at: 'inputs'.
			inputs size = 1 and: [(inputs first at: 'id') = definition]]].
	matches size = 1 ifFalse: [ ^ nil ].
	recipe := matches first.
	^ {recipe at: 'offer'. recipe at: 'product'. recipe at: 'label'.
		(recipe at: 'levels') collect: [:level | catalog cycleTerms: level]}
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleReplyFor: state at: key [
	^ self cycleSummaryFor: ((state isNil or: [state isEmpty])
		ifTrue: [state]
		ifFalse: [state copyWith: (self cycleDetailsAt: key)])
]

{ #category : 'manufacturing' }
CCraftingMachine >> cycleSummaryFor: state [
	| item |
	state ifNil: [ ^ {#[]. 409} ].
	state isEmpty ifTrue: [ ^ {'[]' utf8Encoded. 0} ].
	item := state first.
	^ {(STONJSON toString: {{item itemIdentifier. item definitionIdentifier. item displayName. item count.
		'Resources'. state second. state third. state fourth. state fifth. state sixth}}) utf8Encoded. 0}
]

{ #category : 'assembly' }
CCraftingMachine >> isOperational [
	^ self assembly ifNil: [false] ifNotNil: [:layout | layout isOperational]
]

{ #category : 'accessing' }
CCraftingMachine >> listAt: key time: now [
	^ self cycleReplyFor: (self cycleAt: key time: now) at: key
]

{ #category : 'accessing' }
CCraftingMachine >> on: aStore catalog: aCatalog definition: aDefinition [
	store := aStore.
	catalog := aCatalog.
	machine := aDefinition
]

{ #category : 'manufacturing' }
CCraftingMachine >> raiseCycleQueueBonusAt: key to: bonus [
	"Trusted progression hook under the service lock. An absolute award makes replay harmless.
	No player command grants these slots."
	| slot |
	(bonus isInteger and: [bonus between: 1 and: 2147483647 - (machine at: 'queueCapacity')]) ifFalse: [ ^ false ].
	slot := key copyWith: #queueBonus.
	((store deviceState at: slot ifAbsent: [0]) >= bonus) ifTrue: [ ^ false ].
	store saveAfter: [

		store deviceState at: slot put: bonus ].
	^ true
]

{ #category : 'manufacturing' }
CCraftingMachine >> recipeProgressFor: player [
	^ catalog recipes collect: [:recipe |
		| count id threshold |
		id := recipe at: 'id'.
		threshold := recipe at: 'proficiency'.
		count := store deviceState at: {#recipeOutputs. player. id} ifAbsent: [0].
		{id. count. threshold. count >= threshold}]
]

{ #category : 'manufacturing' }
CCraftingMachine >> resourceLevelFor: recipe input: count [
	"The loaded quantity must identify exactly one authored run."
	| levels previous |
	recipe ifNil: [ ^ nil ].
	levels := recipe fourth.
	(levels collect: #first) = #('Single' 'Bulk' 'Mass') ifFalse: [ ^ nil ].
	(levels collect: #second) = #(1 10 100) ifFalse: [ ^ nil ].
	previous := 0.
	levels do: [:level |
		(level size = 7 and: [level third > previous and: [level allButFirst allSatisfy: [:n | n isInteger and: [n positive]]]]) ifFalse: [ ^ nil ].
		previous := level third ].
	^ levels detect: [:level | level third = count] ifNone: [nil]
]

{ #category : 'manufacturing' }
CCraftingMachine >> startCycle: order at: key time: now [
	store deviceState at: key put: {order first}.
	store deviceState at: (key copyWith: #finisher) put:
		{order first itemIdentifier. now + order fifth fourth. order second. order third. order fourth. order fifth. (order size >= 6 ifTrue: [order sixth] ifFalse: [nil]). (order size >= 7 ifTrue: [order seventh] ifFalse: [#()])}
]
