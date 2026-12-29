"
I am P3DatabaseDriver, a Glorp Database Driver using the P3Client for PostgreSQL.

Installation

  PharoDatabaseAccessor DefaultDriver: P3DatabaseDriver.

Configure your session using a Glorp Login object

  Login new
    database: PostgreSQLPlatform new;
    username: 'username';
    password: 'password';
    connectString: 'host:5432_databasename';
    encodingStrategy: #utf8;
    yourself.
"
Class {
	#name : 'P3DatabaseDriver',
	#superclass : 'DatabaseDriver',
	#instVars : [
		'rowCount',
		'preparedStatements',
		'preparedStatementCacheLock'
	],
	#category : 'P3-Glorp',
	#package : 'P3-Glorp'
}

{ #category : 'executing' }
P3DatabaseDriver >> basicExecuteSQLString: aString [
	| result |
	result := connection query: aString.
	rowCount := result totalRowCount.
	^ (result hasData ifTrue: [ result data ] ifFalse: [ #() ]) readStream
]

{ #category : 'executing' }
P3DatabaseDriver >> basicExecuteSQLString: aString binding: aBindingArray [

	| result statement bindings |
	aBindingArray isEmpty ifTrue: [ ^ self basicExecuteSQLString: aString ].
	statement := self preparedStatementFor: aString.
	bindings := self bindings: aBindingArray for: statement.
	result := [ statement query: bindings ]
		on: P3Error
		do: [ :error |
			((error code = '0A000') and: [ error message includesSubstring: 'cached plan must not change result type' ])
				ifFalse: [ error pass ].
			self discardPreparedStatement: statement for: aString.
			connection transactionStatus = $I
				ifTrue: [
					statement := self preparedStatementFor: aString.
					bindings := self bindings: aBindingArray for: statement.
					statement query: bindings ]
				ifFalse: [ error pass ] ].
	rowCount := result totalRowCount.
	^ (result hasData ifTrue: [ result data ] ifFalse: [ #() ]) readStream
]

{ #category : 'transactions' }
P3DatabaseDriver >> beginTransaction [
	connection execute: 'BEGIN TRANSACTION'
]

{ #category : 'private' }
P3DatabaseDriver >> bindings: aBindingArray for: aStatement [

	^ Array streamContents: [ :bindings |
		1 to: aBindingArray size do: [ :index |
			| value description |
			value := aBindingArray at: index.
			description := aStatement paramDescriptions at: index.
			(description typeOid = 17 and: [ value isString ]) ifTrue: [
				value := ByteArray new: value size streamContents: [ :bytes |
					value do: [ :character | bytes nextPut: character codePoint ] ] ].
			bindings nextPut: value ] ]
]

{ #category : 'transactions' }
P3DatabaseDriver >> commitTransaction [
	"After an error inside the transaction the server answers COMMIT with the tag ROLLBACK and no error of its own."

	| result |
	result := connection execute: 'COMMIT TRANSACTION'.
	result = 'COMMIT' ifFalse: [ (P3Error commitReportedAs: result) signal ]
]

{ #category : 'accessing' }
P3DatabaseDriver >> connect: aLogin [
	connection := self connectionClass new.
	connection 
		host: aLogin host;
		port: aLogin port asInteger;
		database: aLogin databaseName;
		user: aLogin username;
		password: aLogin password.
	connection connect
]

{ #category : 'accessing' }
P3DatabaseDriver >> connectSSL: aLogin [
	connection := self connectionClass new.
	connection
		setSSL;
		host: aLogin host;
		port: aLogin port asInteger;
		database: aLogin databaseName;
		user: aLogin username;
		password: aLogin password.
	connection connectSSL
]

{ #category : 'accessing' }
P3DatabaseDriver >> connectionClass [
	^ P3Client
]

{ #category : 'private' }
P3DatabaseDriver >> discardPreparedStatement: aStatement for: anSQLString [

	self ensurePreparedStatementCache.
	preparedStatementCacheLock critical: [
		(preparedStatements at: anSQLString ifAbsent: [ nil ]) == aStatement
			ifTrue: [
				preparedStatements removeKey: anSQLString.
				aStatement close ]]
]

{ #category : 'private' }
P3DatabaseDriver >> ensurePreparedStatementCache [

	preparedStatements ifNil: [ preparedStatements := OrderedDictionary new ].
	preparedStatementCacheLock ifNil: [ preparedStatementCacheLock := Semaphore forMutualExclusion ]
]

{ #category : 'initialization' }
P3DatabaseDriver >> initialize [

	super initialize.
	preparedStatements := OrderedDictionary new.
	preparedStatementCacheLock := Semaphore forMutualExclusion
]

{ #category : 'testing' }
P3DatabaseDriver >> isConnected [
	^ connection notNil and: [ connection isConnected ]
]

{ #category : 'login' }
P3DatabaseDriver >> logout [

	connection ifNotNil: [
		connection close.
		connection := nil ].
	self ensurePreparedStatementCache.
	preparedStatementCacheLock critical: [ preparedStatements removeAll ]
]

{ #category : 'private' }
P3DatabaseDriver >> preparedStatementFor: anSQLString [

	self ensurePreparedStatementCache.
	^ preparedStatementCacheLock critical: [
		| statement oldestSQL evicted |
		statement := preparedStatements removeKey: anSQLString ifAbsent: [ nil ].
		statement ifNil: [ statement := connection prepare: anSQLString ].
		preparedStatements at: anSQLString put: statement.
		preparedStatements size > self preparedStatementLimit ifTrue: [
			oldestSQL := preparedStatements keys first.
			evicted := preparedStatements removeKey: oldestSQL.
			evicted close ].
		statement]
]

{ #category : 'accessing' }
P3DatabaseDriver >> preparedStatementLimit [

	^ 256
]

{ #category : 'transactions' }
P3DatabaseDriver >> rollbackTransaction [
	connection execute: 'ROLLBACK TRANSACTION'
]

{ #category : 'accessing' }
P3DatabaseDriver >> rowCount [
	^ rowCount
]
