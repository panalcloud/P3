"
I map PostgreSQL type OIDs to P3TypeMapping objects. The standard map (see #standard) is built once, shared and read-only. A connection works on an extension (see #extension): its own mappings are looked up first, then those of the map it extends, so a connection can add types or overload converters without touching the standard map or any other connection.
"
Class {
	#name : 'P3TypeMap',
	#superclass : 'Object',
	#instVars : [
		'mappings',
		'parent',
		'isFrozen',
		'unknownNames',
		'unknownNamesMutex'
	],
	#classVars : [
		'Standard'
	],
	#category : 'P3-Support',
	#package : 'P3',
	#tag : 'Support'
}

{ #category : 'initialization' }
P3TypeMap class >> initialize [
	"Drop the standard map, so that it is built again from #newStandard when next used."

	Standard := nil
]

{ #category : 'instance creation' }
P3TypeMap class >> newStandard [
	"Map every type of PostgreSQL 18 that a result column can have, see P3BuiltInTypeTest>>#testEveryBuiltInTypeIsMapped.
	Types without a Smalltalk value of their own are read as the text the server sends."

	| map |
	map := self new.
	#(
			16 #(bool #convertBooleanFrom:length:description:) 
			17 #(bytea #convertByteArrayFrom:length:description:) 
			18 #(#'"char"' #convertCharacterFrom:length:description:)
			19 #(name #convertStringFrom:length:description:) 
			20 #(int8 #convertIntegerFrom:length:description:) 
			21 #(int2 #convertIntegerFrom:length:description:) 
			22 #(int2vector #convertIntegerVectorFrom:length:description:)
			23 #(int4 #convertIntegerFrom:length:description:) 
			24 #(regproc #convertStringFrom:length:description:)
			25 #(text #convertStringFrom:length:description:) 
			26 #(oid #convertIntegerFrom:length:description:) 
			28 #(xid #convertIntegerFrom:length:description:)
			29 #(cid #convertIntegerFrom:length:description:)
			5069 #(xid8 #convertIntegerFrom:length:description:)
			194 #(pg_node_tree #convertStringFrom:length:description:)
			700 #(float4 #convertFloatFrom:length:description:) 
			701 #(float8 #convertFloatFrom:length:description:) 
			1042 #(bpchar #convertStringFrom:length:description:) 
			1043 #(varchar #convertStringFrom:length:description:)
			1560 #(bit #convertFixedBitStringFrom:length:description:)
			1562 #(varbit #convertBitStringFrom:length:description:)
			1700 #(numeric #convertScaledDecimalFrom:length:description:) 
			2278 #(void #convertVoidFrom:length:description:)
			"chronology"
			1082 #(date #convertDateFrom:length:description:) 
			1083 #(time #convertTimeFrom:length:description:) 
			1114 #(timestamp #convertDateAndTimeWithoutTimezoneFrom:length:description:) 
			1184 #(timestamptz #convertDateAndTimeFrom:length:description:)
			1186 #(interval #convertIntervalFrom:length:description:)
			1266 #(timetz #convertTimeWithTimezoneFrom:length:description:)
			"special"
			114 #(json #convertJsonFrom:length:description:)
			2950 #(uuid #convertUuidFrom:length:description:)
			3802 #(jsonb #convertJsonFrom:length:description:)
			"read as their text"
			27 #(tid #convertStringFrom:length:description:)
			142 #(xml #convertStringFrom:length:description:)
			650 #(cidr #convertStringFrom:length:description:)
			869 #(inet #convertStringFrom:length:description:)
			774 #(macaddr8 #convertStringFrom:length:description:)
			829 #(macaddr #convertStringFrom:length:description:)
			790 #(money #convertStringFrom:length:description:)
			1033 #(aclitem #convertStringFrom:length:description:)
			1790 #(refcursor #convertStringFrom:length:description:)
			2970 #(txid_snapshot #convertStringFrom:length:description:)
			5038 #(pg_snapshot #convertStringFrom:length:description:)
			3220 #(pg_lsn #convertStringFrom:length:description:)
			3614 #(tsvector #convertStringFrom:length:description:)
			3615 #(tsquery #convertStringFrom:length:description:)
			3642 #(gtsvector #convertStringFrom:length:description:)
			4072 #(jsonpath #convertStringFrom:length:description:)
			2202 #(regprocedure #convertStringFrom:length:description:)
			2203 #(regoper #convertStringFrom:length:description:)
			2204 #(regoperator #convertStringFrom:length:description:)
			2205 #(regclass #convertStringFrom:length:description:)
			2206 #(regtype #convertStringFrom:length:description:)
			3734 #(regconfig #convertStringFrom:length:description:)
			3769 #(regdictionary #convertStringFrom:length:description:)
			4089 #(regnamespace #convertStringFrom:length:description:)
			4096 #(regrole #convertStringFrom:length:description:)
			4191 #(regcollation #convertStringFrom:length:description:)
			3361 #(pg_ndistinct #convertStringFrom:length:description:)
			3402 #(pg_dependencies #convertStringFrom:length:description:)
			4600 #(pg_brin_bloom_summary #convertStringFrom:length:description:)
			4601 #(pg_brin_minmax_multi_summary #convertStringFrom:length:description:)
			5017 #(pg_mcv_list #convertStringFrom:length:description:)
			"pseudo types a result column can have: an anonymous row, C string, untyped literal, pg_stats arrays"
			2249 #(record #convertStringFrom:length:description:)
			2275 #(cstring #convertStringFrom:length:description:)
			705 #(unknown #convertStringFrom:length:description:)
			2277 #(anyarray #convertStringFrom:length:description:)
			"arrays with their own parser"
			1000 #(#'_bool' #convertBooleanArrayFrom:length:description:)
			1007 #(#'_int4' #convertIntegerArrayFrom:length:description:)
			1009 #(#'_text' #convertStringArrayFrom:length:description:)
			1015 #(#'_varchar' #convertStringArrayFrom:length:description:)
			1022 #(#'_float8' #convertFloatArrayFrom:length:description:)
			1028 #(#'_oid' #convertIntegerArrayFrom:length:description:)
			1034 #(#'_aclitem' #convertStringArrayFrom:length:description:)
			"geometric"
			600 #(point #convertPointFrom:length:description:)
			601 #(lseg #convertLineSegmentFrom:length:description:)
			602 #(path #convertPathFrom:length:description:)
			603 #(box #convertBoxFrom:length:description:)
			604 #(polygon #convertPolygonFrom:length:description:)
			628 #(line #convertLineFrom:length:description:)
			718 #(circle #convertCircleFrom:length:description:)
			"vectors"
			30 #( oidvector #convertIntegerVectorFrom:length:description: )
		) pairsDo: [ :oid :type |
			map mapOid: oid type: type first to: type second ].
	"ranges and multiranges: oid, name, subtype oid"
	#( 3904 int4range 23  3926 int8range 20  3906 numrange 1700
		3908 tsrange 1114  3910 tstzrange 1184  3912 daterange 1082 ) groupsOf: 3 atATimeDo: [ :each |
			map mapRangeOid: each first type: each second subtypeOid: each third ].
	#( 4451 int4multirange 23  4536 int8multirange 20  4532 nummultirange 1700
		4533 tsmultirange 1114  4534 tstzmultirange 1184  4535 datemultirange 1082 ) groupsOf: 3 atATimeDo: [ :each |
			map mapMultirangeOid: each first type: each second subtypeOid: each third ].
	"arrays read through the converter of their element type: array oid, name, element oid"
	#( 1003 _name 19  1005 _int2 21  1014 _bpchar 1042  1016 _int8 20  1021 _float4 700
		1115 _timestamp 1114  1182 _date 1082  1185 _timestamptz 1184  1231 _numeric 1700
		2951 _uuid 2950  3807 _jsonb 3802  271 _xid8 5069
		143 _xml 142  199 _json 114  629 _line 628  651 _cidr 650  719 _circle 718
		775 _macaddr8 774  791 _money 790  1001 _bytea 17  1002 _char 18  1006 _int2vector 22
		1008 _regproc 24  1010 _tid 27  1011 _xid 28  1012 _cid 29  1013 _oidvector 30
		1017 _point 600  1018 _lseg 601  1019 _path 602  1020 _box 603  1027 _polygon 604
		1040 _macaddr 829  1041 _inet 869  1183 _time 1083  1187 _interval 1186  1263 _cstring 2275
		1270 _timetz 1266  1561 _bit 1560  1563 _varbit 1562  2201 _refcursor 1790
		2207 _regprocedure 2202  2208 _regoper 2203  2209 _regoperator 2204  2210 _regclass 2205
		2211 _regtype 2206  2949 _txid_snapshot 2970  3221 _pg_lsn 3220  3643 _tsvector 3614
		3644 _gtsvector 3642  3645 _tsquery 3615  3735 _regconfig 3734  3770 _regdictionary 3769
		3905 _int4range 3904  3907 _numrange 3906  3909 _tsrange 3908  3911 _tstzrange 3910
		3913 _daterange 3912  3927 _int8range 3926  4073 _jsonpath 4072  4090 _regnamespace 4089
		4097 _regrole 4096  4192 _regcollation 4191  5039 _pg_snapshot 5038
		6150 _int4multirange 4451  6151 _nummultirange 4532  6152 _tsmultirange 4533
		6153 _tstzmultirange 4534  6155 _datemultirange 4535  6157 _int8multirange 4536
		2287 _record 2249 ) groupsOf: 3 atATimeDo: [ :each |
			map mapArrayOid: each first type: each second elementOid: each third ].
	^ map freeze
]

{ #category : 'accessing' }
P3TypeMap class >> standard [
	"The shared, read-only map of the types P3 reads out of the box."

	^ Standard ifNil: [ Standard := self newStandard ]
]

{ #category : 'extending' }
P3TypeMap >> add: aMapping [
	isFrozen ifTrue: [ ^ self error: 'This type map is read-only, use an extension of it' ].
	^ mappings at: aMapping oid put: aMapping
]

{ #category : 'extending' }
P3TypeMap >> extension [
	"Answer a new, empty and changeable map that falls back to me."

	^ self class new
		parent: self;
		yourself
]

{ #category : 'extending' }
P3TypeMap >> freeze [
	"After this I refuse changes."

	isFrozen := true
]

{ #category : 'initialization' }
P3TypeMap >> initialize [
	super initialize.
	mappings := IdentityDictionary new.
	unknownNames := IdentityDictionary new.
	unknownNamesMutex := Mutex new.
	isFrozen := false
]

{ #category : 'extending' }
P3TypeMap >> mapArrayOid: anArrayOid type: aTypeName elementOid: anElementOid [
	"Read arrays of type anArrayOid with the converter of the element type, which may be mapped later."

	^ self add: (P3TypeMapping arrayOid: anArrayOid name: aTypeName elementOid: anElementOid)
]

{ #category : 'extending' }
P3TypeMap >> mapMultirangeOid: aMultirangeOid type: aTypeName subtypeOid: aSubtypeOid [
	"Read multiranges of type aMultirangeOid as an Array of P3Range, see #mapRangeOid:type:subtypeOid:"

	^ self add: (P3TypeMapping multirangeOid: aMultirangeOid name: aTypeName subtypeOid: aSubtypeOid)
]

{ #category : 'extending' }
P3TypeMap >> mapOid: anOid type: aTypeName to: aSelectorOrBlock [
	"Read values of type anOid with aSelectorOrBlock, replacing any earlier mapping of it."

	^ self add: (P3TypeMapping oid: anOid name: aTypeName converter: aSelectorOrBlock)
]

{ #category : 'extending' }
P3TypeMap >> mapRangeOid: aRangeOid type: aTypeName subtypeOid: aSubtypeOid [
	"Read ranges of type aRangeOid as P3Range, with bounds read by the converter of the subtype, which may be mapped later."

	^ self add: (P3TypeMapping rangeOid: aRangeOid name: aTypeName subtypeOid: aSubtypeOid)
]

{ #category : 'accessing' }
P3TypeMap >> mappingAt: anOid ifAbsent: aBlock [
	^ mappings
		at: anOid
		ifAbsent: [ parent
			ifNil: [ aBlock value ]
			ifNotNil: [ parent mappingAt: anOid ifAbsent: aBlock ] ]
]

{ #category : 'accessing' }
P3TypeMap >> nameAt: anOid ifAbsent: aBlock [
	^ (self mappingAt: anOid ifAbsent: [ ^ aBlock value ]) name
]

{ #category : 'private' }
P3TypeMap >> newUnknownNameAt: anOid [
	"Stream 'oid' and the digits of anOid. An OID is a SmallInteger, which prints its digits straight onto the stream."

	^ (String streamContents: [ :stream |
		stream nextPutAll: 'oid'.
		anOid printOn: stream ]) asSymbol
]

{ #category : 'accessing' }
P3TypeMap >> oids [
	"The OIDs I can read, including those of the map I extend."

	^ parent
		ifNil: [ mappings keys ]
		ifNotNil: [ (parent oids , mappings keys) asSet asArray ]
]

{ #category : 'extending' }
P3TypeMap >> parent: aTypeMap [
	parent := aTypeMap
]

{ #category : 'extending' }
P3TypeMap >> restoreOid: anOid [
	"Drop my own mapping of anOid, so the one of the map I extend applies again."

	isFrozen ifTrue: [ ^ self error: 'This type map is read-only, use an extension of it' ].
	mappings removeKey: anOid ifAbsent: [ ]
]

{ #category : 'accessing' }
P3TypeMap >> supportedTypes [
	"The names of the types I can read."

	^ self oids collect: [ :oid | self nameAt: oid ifAbsent: [ oid ] ]
]

{ #category : 'accessing' }
P3TypeMap >> typeNameAt: anOid [
	"The name of the type, as a Symbol. A type I do not know is named after its OID, like #oid869."

	^ self nameAt: anOid ifAbsent: [ self unknownNameAt: anOid ]
]

{ #category : 'private' }
P3TypeMap >> unknownNameAt: anOid [
	"The Symbol is built once per OID, because the same few unknown types come back for every row of a result."

	^ unknownNamesMutex critical: [
		unknownNames at: anOid ifAbsentPut: [ self newUnknownNameAt: anOid ] ]
]
