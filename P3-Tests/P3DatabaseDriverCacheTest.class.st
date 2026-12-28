Class {
	#name : 'P3DatabaseDriverCacheTest',
	#superclass : 'TestCase',
	#instVars : [
		'driver',
		'prepareCount',
		'boundQueryCount',
		'simpleQueryCount',
		'closeCount',
		'nextQueryError',
		'transactionStatus'
	],
	#category : 'P3-Tests',
	#package : 'P3-Tests'
}

{ #category : 'helpers' }
P3DatabaseDriverCacheTest >> cachedPlanError [

	^ P3Error new
		info: { $C -> '0A000'. $M -> 'cached plan must not change result type' } asDictionary;
		yourself
]

{ #category : 'connection stub' }
P3DatabaseDriverCacheTest >> close [

	closeCount := closeCount + 1
]

{ #category : 'result stub' }
P3DatabaseDriverCacheTest >> data [

	^ #()
]

{ #category : 'result stub' }
P3DatabaseDriverCacheTest >> hasData [

	^ false
]

{ #category : 'connection stub' }
P3DatabaseDriverCacheTest >> prepare: anSQLString [

	prepareCount := prepareCount + 1.
	^ self
]

{ #category : 'connection stub' }
P3DatabaseDriverCacheTest >> query: aStringOrBindings [

	aStringOrBindings isString
		ifTrue: [ simpleQueryCount := simpleQueryCount + 1 ]
		ifFalse: [
			boundQueryCount := boundQueryCount + 1.
			nextQueryError ifNotNil: [
				| error |
				error := nextQueryError.
				nextQueryError := nil.
				error signal ] ].
	^ self
]

{ #category : 'running' }
P3DatabaseDriverCacheTest >> setUp [

	super setUp.
	prepareCount := 0.
	boundQueryCount := 0.
	simpleQueryCount := 0.
	closeCount := 0.
	nextQueryError := nil.
	transactionStatus := $I.
	driver := P3DatabaseDriver new.
	driver connection: self
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testCacheEvictsLeastRecentlyUsedStatement [

	| sqls lastSQL |
	sqls := (1 to: driver preparedStatementLimit) collect: [ :index |
		'SELECT $1::int + ' , index printString ].
	sqls do: [ :sql |
		driver basicExecuteSQLString: sql binding: #( 1 ) ].
	driver basicExecuteSQLString: sqls first binding: #( 1 ).
	lastSQL := 'SELECT $1::int + ' , (driver preparedStatementLimit + 1) printString.
	driver basicExecuteSQLString: lastSQL binding: #( 1 ).
	self assert: prepareCount equals: driver preparedStatementLimit + 1.
	self assert: closeCount equals: 1.
	driver basicExecuteSQLString: sqls first binding: #( 1 ).
	self assert: prepareCount equals: driver preparedStatementLimit + 1.
	driver basicExecuteSQLString: sqls second binding: #( 1 ).
	self assert: prepareCount equals: driver preparedStatementLimit + 2.
	self assert: closeCount equals: 2
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testCachedPlanErrorEvictsAndSignalsInsideTransaction [

	transactionStatus := $E.
	nextQueryError := self cachedPlanError.
	self should: [ driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 1 ) ] raise: P3Error.
	self assert: prepareCount equals: 1.
	self assert: closeCount equals: 1.
	transactionStatus := $I.
	driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 2 ).
	self assert: prepareCount equals: 2.
	self assert: boundQueryCount equals: 2
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testCachedPlanErrorRetriesOutsideTransaction [

	nextQueryError := self cachedPlanError.
	driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 1 ).
	self assert: prepareCount equals: 2.
	self assert: boundQueryCount equals: 2.
	self assert: closeCount equals: 1
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testEmptyBindingsUseSimpleQuery [

	driver basicExecuteSQLString: 'SELECT 1' binding: #().
	self assert: simpleQueryCount equals: 1.
	self assert: prepareCount equals: 0.
	self assert: boundQueryCount equals: 0
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testExistingDriverInitializesCacheLazily [

	driver instVarNamed: 'preparedStatements' put: nil.
	driver instVarNamed: 'preparedStatementCacheLock' put: nil.
	driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 1 ).
	self assert: prepareCount equals: 1
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testLogoutForgetsCachedStatements [

	driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 1 ).
	driver logout.
	driver connection: self.
	driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 2 ).
	self assert: prepareCount equals: 2
]

{ #category : 'tests' }
P3DatabaseDriverCacheTest >> testSameSQLUsesOnePrepareAndNoClose [

	10 timesRepeat: [
		driver basicExecuteSQLString: 'SELECT $1::int' binding: #( 1 ) ].
	self assert: prepareCount equals: 1.
	self assert: boundQueryCount equals: 10.
	self assert: closeCount equals: 0
]

{ #category : 'result stub' }
P3DatabaseDriverCacheTest >> totalRowCount [

	^ 0
]

{ #category : 'connection stub' }
P3DatabaseDriverCacheTest >> transactionStatus [

	^ transactionStatus
]
