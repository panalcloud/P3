"
I test the opt-in fallback of P3Client>>#enableUnknownTypesAsText: where a column type P3 has no converter for is answered as the text the server sent, and the connection stays usable. The fallback survives a reconnect, and P3Client class>>#unknownTypesAsTextByDefault: makes it the default of new clients.
"
Class {
	#name : 'P3UnknownTypeTest',
	#superclass : 'P3ResponseTestCase',
	#category : 'P3-Tests',
	#package : 'P3-Tests'
}

{ #category : 'running' }
P3UnknownTypeTest >> setUp [
	super setUp.
	self createUnknownType.
	client enableUnknownTypesAsText: true
]

{ #category : 'tests' }
P3UnknownTypeTest >> testClassSideDefaultAppliesToNewClients [
	| other |
	[ P3Client unknownTypesAsTextByDefault: true.
	other := P3Client new url: P3ClientTest url; yourself.
	self assert: other isUnknownTypesAsTextEnabled.
	[ self assert: (other query: 'SELECT ''a''::p3_unknown_type') firstFieldOfFirstRecord equals: 'a' ]
		ensure: [ other close ].
	P3Client unknownTypesAsTextByDefault: false.
	self deny: P3Client new isUnknownTypesAsTextEnabled ]
		ensure: [ P3Client unknownTypesAsTextByDefault: false ]
]

{ #category : 'tests' }
P3UnknownTypeTest >> testFallbackCanBeDisabledAgain [
	client enableUnknownTypesAsText: false.
	self deny: client isUnknownTypesAsTextEnabled.
	self should: [ client query: 'SELECT ''a''::p3_unknown_type' ] raise: P3Error
]

{ #category : 'tests' }
P3UnknownTypeTest >> testFallbackSurvivesReconnect [
	self assert: client isUnknownTypesAsTextEnabled.
	client close.
	self
		assert: (client query: 'SELECT ''a''::p3_unknown_type') firstFieldOfFirstRecord
		equals: 'a'
]

{ #category : 'tests' }
P3UnknownTypeTest >> testUnknownScalarTypesAnswerTheirText [
	"An enum that was not loaded, an array of it, and the row type of a table have no converter.
	Each answers the server's own text of it."

	#( '''b''::p3_unknown_type' 'ARRAY[''a'', ''b'']::p3_unknown_type[]' '(SELECT t FROM pg_am t LIMIT 1)' ) do: [ :each | | record |
		record := (client query: 'SELECT ' , each , ', (' , each , ')::text') firstRecord.
		self assert: record first isString.
		self assert: record first equals: record second ]
]

{ #category : 'tests' }
P3UnknownTypeTest >> testUnknownTypeInPreparedStatementAnswersItsText [
	| statement |
	statement := client prepare: 'SELECT $1::p3_unknown_type' named: 'p3_unknown_type_test'.
	self
		assert: (statement query: #( 'a' )) firstFieldOfFirstRecord
		equals: 'a'
]

{ #category : 'tests' }
P3UnknownTypeTest >> testUnknownTypeKeepsConnectionInStep [
	(client query: 'SELECT ''a''::p3_unknown_type, 1 FROM generate_series(1, 3)') data.
	self
		assert: (client query: 'SELECT 111') data
		equals: #( #( 111 ) )
]
