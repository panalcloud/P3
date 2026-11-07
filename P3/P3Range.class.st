"
I am a value of a PostgreSQL range type, such as int4range, numrange, tsrange or daterange.

I hold a lower and an upper bound and whether each bound is included. A nil bound is unbounded on that side. An empty range has no bounds and is not the same as a range without bounds: (,) holds everything, empty holds nothing.

P3Converter>>#convertRangeFrom:length:description: reads me with #readFrom:bound:, which converts each bound with the converter of the range's subtype. A multirange is read by #readMultirangeFrom:bound: as an Array of me.

	P3Range lower: 1 upper: 5 includesLower: true includesUpper: false.	""[1,5)""
	P3Range empty.
"
Class {
	#name : 'P3Range',
	#superclass : 'Object',
	#instVars : [
		'lower',
		'upper',
		'includesLower',
		'includesUpper',
		'isEmpty'
	],
	#category : 'P3-Objects',
	#package : 'P3',
	#tag : 'Objects'
}

{ #category : 'instance creation' }
P3Range class >> empty [
	^ self new setEmpty
]

{ #category : 'instance creation' }
P3Range class >> lower: lowerBound upper: upperBound includesLower: lowerBoolean includesUpper: upperBoolean [
	^ self new setLower: lowerBound upper: upperBound includesLower: lowerBoolean includesUpper: upperBoolean
]

{ #category : 'private' }
P3Range class >> readBoundFrom: stream bound: aBlock [
	"Answer nil for a bound without text, else aBlock applied to its text. The text runs to the next comma,
	] or ) outside double quotes. A backslash takes the next character as it is, and inside double quotes
	two double quotes stand for one."

	| text |
	(',)]' includes: stream peek) ifTrue: [ ^ nil ].
	text := String streamContents: [ :out | | quoted |
		quoted := false.
		[ stream atEnd or: [ quoted not and: [ ',)]' includes: stream peek ] ] ] whileFalse: [ | char |
			char := stream next.
			char = $\
				ifTrue: [ out nextPut: stream next ]
				ifFalse: [
					char = $"
						ifTrue: [
							(quoted and: [ stream peek = $" ])
								ifTrue: [ out nextPut: stream next ]
								ifFalse: [ quoted := quoted not ] ]
						ifFalse: [ out nextPut: char ] ] ] ].
	^ aBlock value: text
]

{ #category : 'instance creation' }
P3Range class >> readFrom: stream bound: aBlock [
	"Read the text of a range: empty, or [ or ( then the lower bound, a comma, the upper bound, then ] or ).
	aBlock converts the text of a bound to its value. A bound without text is unbounded."

	| includesLower lower upper |
	self skipSeparatorsIn: stream.
	(stream peek ifNotNil: [ :char | char asLowercase = $e ]) ifTrue: [
		stream next: 5.
		^ self empty ].
	includesLower := stream next = $[.
	lower := self readBoundFrom: stream bound: aBlock.
	stream next. "the comma"
	upper := self readBoundFrom: stream bound: aBlock.
	^ self lower: lower upper: upper includesLower: includesLower includesUpper: stream next = $]
]

{ #category : 'instance creation' }
P3Range class >> readMultirangeFrom: stream bound: aBlock [
	"Read the text of a multirange, its ranges between braces separated by commas, as an Array of me."

	self skipSeparatorsIn: stream.
	stream next. "the opening brace"
	^ Array streamContents: [ :ranges |
		[ self skipSeparatorsIn: stream.
		  stream atEnd or: [ stream peekFor: $} ] ] whileFalse: [
			ranges nextPut: (self readFrom: stream bound: aBlock).
			self skipSeparatorsIn: stream.
			stream peekFor: $, ] ]
]

{ #category : 'private' }
P3Range class >> skipSeparatorsIn: stream [
	[ stream atEnd not and: [ stream peek isSeparator ] ] whileTrue: [ stream next ]
]

{ #category : 'comparing' }
P3Range >> = other [
	self == other ifTrue: [ ^ true ].
	self class = other class ifFalse: [ ^ false ].
	^ isEmpty = other isEmpty
		and: [ lower = other lower
		and: [ upper = other upper
		and: [ includesLower = other includesLower
		and: [ includesUpper = other includesUpper ] ] ] ]
]

{ #category : 'comparing' }
P3Range >> hash [
	^ ((isEmpty hash bitXor: lower hash) bitXor: upper hash)
		bitXor: (includesLower hash bitXor: includesUpper hash * 2)
]

{ #category : 'testing' }
P3Range >> includesLower [
	^ includesLower
]

{ #category : 'testing' }
P3Range >> includesUpper [
	^ includesUpper
]

{ #category : 'testing' }
P3Range >> isEmpty [
	^ isEmpty
]

{ #category : 'testing' }
P3Range >> isLowerUnbounded [
	^ isEmpty not and: [ lower isNil ]
]

{ #category : 'testing' }
P3Range >> isUpperUnbounded [
	^ isEmpty not and: [ upper isNil ]
]

{ #category : 'accessing' }
P3Range >> lower [
	"The lower bound, nil when there is none"

	^ lower
]

{ #category : 'printing' }
P3Range >> printBound: bound on: stream [
	bound ifNil: [ ^ self ].
	bound isString
		ifTrue: [ stream nextPutAll: bound ]
		ifFalse: [ stream print: bound ]
]

{ #category : 'printing' }
P3Range >> printOn: stream [
	"Print in the form of the PostgreSQL text of a range, such as [1,5) or empty. A String bound is printed
	as it is, other bounds with their print string."

	isEmpty ifTrue: [ ^ stream nextPutAll: 'empty' ].
	stream nextPut: (includesLower ifTrue: [ $[ ] ifFalse: [ $( ]).
	self printBound: lower on: stream.
	stream nextPut: $,.
	self printBound: upper on: stream.
	stream nextPut: (includesUpper ifTrue: [ $] ] ifFalse: [ $) ])
]

{ #category : 'initialization' }
P3Range >> setEmpty [
	isEmpty := true.
	includesLower := includesUpper := false
]

{ #category : 'initialization' }
P3Range >> setLower: lowerBound upper: upperBound includesLower: lowerBoolean includesUpper: upperBoolean [
	isEmpty := false.
	lower := lowerBound.
	upper := upperBound.
	includesLower := lowerBoolean.
	includesUpper := upperBoolean
]

{ #category : 'accessing' }
P3Range >> upper [
	"The upper bound, nil when there is none"

	^ upper
]
