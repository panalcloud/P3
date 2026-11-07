"
I test that P3 reads every built-in type of the server: the standard type map covers each one (#testEveryBuiltInTypeIsMapped), types without a Smalltalk value of their own answer the text the server sends, arrays read their elements like the element type does, and ranges and multiranges answer P3Range values that agree with the server's own lower, upper, lower_inc, upper_inc and isempty.
"
Class {
	#name : 'P3BuiltInTypeTest',
	#superclass : 'P3ResponseTestCase',
	#category : 'P3-Tests',
	#package : 'P3-Tests'
}

{ #category : 'accessing' }
P3BuiltInTypeTest >> otherElementExpressions [
	"SQL expressions of the element types of the arrays added with them, other than the text types"

	^ #( '''{"a": [1, "b"]}''::json' '''{1,2,3}''::line' '''<(1,2),3>''::circle' '''\x0102ff''::bytea'
		'''x''::"char"' '''1 2''::int2vector' '''5''::xid' '''7''::cid' '''18446744073709551615''::xid8'
		'''1 2''::oidvector' 'point(1,2)' '''[(1,2),(3,4)]''::lseg' '''[(1,2),(3,4)]''::path'
		'''((0,0),(1,1),(1,0))''::polygon' '''((1,1),(0,0))''::box' '''12:34:56''::time' '''1 day 02:00''::interval'
		'''12:34:56+02''::timetz' 'B''101''::bit(3)' 'B''1011''::varbit'
		'''[1,5)''::int4range' '''[1,5)''::int8range' '''[1.5,2.5]''::numrange'
		'''["2020-01-01 10:00","2020-01-02 00:00")''::tsrange' '''["2020-01-01 10:00+00",)''::tstzrange'
		'''[2020-01-01,2020-02-01)''::daterange'
		'''{[1,3),[5,7)}''::int4multirange' '''{[1,3)}''::int8multirange' '''{[1.5,2)}''::nummultirange'
		'''{["2020-01-01 10:00","2020-01-02 00:00")}''::tsmultirange' '''{(,"2020-01-01 10:00+00")}''::tstzmultirange'
		'''{[2020-01-01,2020-02-01)}''::datemultirange' )
]

{ #category : 'tests' }
P3BuiltInTypeTest >> testArrayElementsReadLikeTheirType [
	"An array of each type reads its elements as a column of that type reads its value."

	self textTypeExpressions , self otherElementExpressions do: [ :each | | record |
		record := (client query: 'SELECT ARRAY[' , each , ', NULL], ' , each) firstRecord.
		self assert: record first equals: { record second. nil } ]
]

{ #category : 'tests' }
P3BuiltInTypeTest >> testBoxArrayIsDelimitedBySemicolons [
	"box is the one built-in type whose array elements are separated by ; because its text has commas."

	| record |
	record := (client query: 'SELECT ARRAY[box ''((1,1),(0,0))'', box ''((3,3),(2,2))''], box ''((1,1),(0,0))'', box ''((3,3),(2,2))''') firstRecord.
	self assert: record first equals: { record second. record third }
]

{ #category : 'tests' }
P3BuiltInTypeTest >> testEveryBuiltInTypeIsMapped [
	"Every type the server defines with a fixed OID (below 10000) that a result column can have is in the
	standard map: 165 types in PostgreSQL 18. Not listed: row types of the catalogs and arrays of them, which
	are tables like any other, domains, which a result describes by their base type, and pseudo types that
	no value can have. A type added by a new server version shows up here, and reading it signals until it
	is mapped."

	| rows mapped missing |
	rows := (client query: 'SELECT t.oid::int8, t.typname::text FROM pg_type t
		LEFT JOIN pg_type e ON e.oid = t.typelem AND t.typcategory = ''A''
		WHERE t.oid < 10000
		AND (t.typtype IN (''b'', ''r'', ''m'') OR t.typname IN (''record'', ''_record'', ''cstring'', ''unknown'', ''anyarray'', ''void''))
		AND coalesce(e.typtype, ''b'') NOT IN (''c'', ''d'')
		ORDER BY t.oid') data.
	self assert: rows size > 100.
	mapped := P3TypeMap standard oids asSet.
	missing := rows reject: [ :each | mapped includes: each first ].
	self assert: missing isEmpty description: [ 'Types without a mapping: ' , missing printString ]
]

{ #category : 'tests' }
P3BuiltInTypeTest >> testMultirangesAreArraysOfTheirRanges [
	#( '''{[1,3),[5,7)}''::int4multirange' '''{}''::int4multirange' '''{[1,3), (8,)}''::int8multirange'
		'''{[1.5,2)}''::nummultirange' '''{["2020-01-01 10:00","2020-01-02 00:00")}''::tsmultirange'
		'''{(,"2020-01-01 10:00+00")}''::tstzmultirange' '''{[2020-01-01,2020-02-01),[2020-03-01,)}''::datemultirange' ) do: [ :each | | record |
		record := (client query: 'SELECT m, ARRAY(SELECT unnest(m)) FROM (SELECT ' , each , ' AS m) t') firstRecord.
		self assert: record first class equals: Array.
		self assert: record first equals: record second ]
]

{ #category : 'tests' }
P3BuiltInTypeTest >> testRangesAgreeWithTheServer [
	"Each range answers the bounds, inclusiveness and emptiness the server reports for it."

	#( '''[1,5)''::int4range' '''[1,5]''::int4range' '''(1,5]''::int4range' '''empty''::int4range' '''(,5)''::int4range'
		'''[3,)''::int8range' '''(,)''::int8range' '''[-9223372036854775808,9223372036854775807)''::int8range'
		'''(1.5,2.25]''::numrange' '''[0.001,)''::numrange'
		'''["2020-01-01 10:00","2020-01-02 00:00:00.5")''::tsrange' '''("2020-01-01 10:00+02",)''::tstzrange'
		'''[2020-01-01,2020-02-01]''::daterange' '''empty''::daterange' ) do: [ :each | | record range |
		record := (client query: 'SELECT r, lower(r), upper(r), lower_inc(r), upper_inc(r), isempty(r) FROM (SELECT ' , each , ' AS r) t') firstRecord.
		range := record first.
		self assert: (range isKindOf: P3Range).
		self assert: range lower equals: record second.
		self assert: range upper equals: record third.
		self assert: range includesLower equals: record fourth.
		self assert: range includesUpper equals: record fifth.
		self assert: range isEmpty equals: record sixth ]
]

{ #category : 'tests' }
P3BuiltInTypeTest >> testTextTypesAnswerTheirText [
	"Each value equals the server's own text of it, so the test does not depend on settings such as lc_monetary."

	self textTypeExpressions do: [ :each | | record |
		record := (client query: 'SELECT ' , each , ', (' , each , ')::text') firstRecord.
		self assert: record first equals: record second.
		self assert: (record first isNil or: [ record first isString ]) ]
]

{ #category : 'accessing' }
P3BuiltInTypeTest >> textTypeExpressions [
	"SQL expressions of the types read as the text the server sends"

	^ #( '''(0,1)''::tid' '''<a>x</a>''::xml' '''10.0.0.0/8''::cidr' '''10.0.0.1/8''::inet'
		'''08:00:2b:01:02:03''::macaddr' '''08:00:2b:01:02:03:04:05''::macaddr8' '1.5::money'
		'(SELECT relacl[1] FROM pg_class WHERE relacl IS NOT NULL LIMIT 1)' '''c1''::refcursor'
		'txid_current_snapshot()' 'pg_current_snapshot()' '''0/16B3748''::pg_lsn'
		'''a fat cat''::tsvector' '''a & b''::tsquery' '''$.a[*] ? (@ > 1)''::jsonpath'
		'''pg_class''::regclass' '''int4''::regtype' '''now''::regproc' '''sum(int4)''::regprocedure'
		'''||/''::regoper' '''+(int4,int4)''::regoperator' '''english''::regconfig' '''simple''::regdictionary'
		'''public''::regnamespace' 'current_user::regrole' '''"C"''::regcollation'
		'ROW(1, ''a b'')' 'textout(''x'')' )
]
