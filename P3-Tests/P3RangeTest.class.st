"
I test P3Range without a server: reading the text of ranges and multiranges, with quoted and escaped bounds, unbounded sides and empty ranges, and equality and printing.
"
Class {
	#name : 'P3RangeTest',
	#superclass : 'TestCase',
	#category : 'P3-Tests',
	#package : 'P3-Tests'
}

{ #category : 'private' }
P3RangeTest >> read: aString [
	^ P3Range readFrom: aString readStream bound: [ :text | text ]
]

{ #category : 'tests' }
P3RangeTest >> testDoubledQuoteInsideQuotesIsOneQuote [
	self assert: (self read: '["a""b",z)') lower equals: 'a"b'
]

{ #category : 'tests' }
P3RangeTest >> testEmpty [
	| range |
	range := self read: 'empty'.
	self assert: range isEmpty.
	self assert: range equals: P3Range empty.
	self assert: range printString equals: 'empty'
]

{ #category : 'tests' }
P3RangeTest >> testEmptyQuotedBoundIsNotUnbounded [
	| range |
	range := self read: '["",x)'.
	self assert: range lower equals: ''.
	self deny: range isLowerUnbounded
]

{ #category : 'tests' }
P3RangeTest >> testEqualityAndPrinting [
	| range |
	range := P3Range lower: 1 upper: 5 includesLower: true includesUpper: false.
	self assert: range equals: (P3Range lower: 1 upper: 5 includesLower: true includesUpper: false).
	self assert: range hash equals: (P3Range lower: 1 upper: 5 includesLower: true includesUpper: false) hash.
	self deny: range equals: (P3Range lower: 1 upper: 5 includesLower: true includesUpper: true).
	self deny: range equals: P3Range empty.
	self assert: range printString equals: '[1,5)'.
	self assert: (P3Range lower: nil upper: 'x' includesLower: false includesUpper: true) printString equals: '(,x]'
]

{ #category : 'tests' }
P3RangeTest >> testMissingBoundsAreUnbounded [
	| range |
	range := self read: '(,)'.
	self assert: range lower isNil.
	self assert: range upper isNil.
	self assert: range isLowerUnbounded.
	self assert: range isUpperUnbounded.
	self deny: range isEmpty
]

{ #category : 'tests' }
P3RangeTest >> testMultirange [
	| ranges |
	ranges := P3Range readMultirangeFrom: '{[1,3), ["a,b",)}' readStream bound: [ :text | text ].
	self assert: ranges equals: {
		P3Range lower: '1' upper: '3' includesLower: true includesUpper: false.
		P3Range lower: 'a,b' upper: nil includesLower: true includesUpper: false }.
	self assert: (P3Range readMultirangeFrom: '{}' readStream bound: [ :text | text ]) equals: #()
]

{ #category : 'tests' }
P3RangeTest >> testQuotedBoundsKeepTheirDelimiters [
	| range |
	range := self read: '["a,b","c\"d)"]'.
	self assert: range lower equals: 'a,b'.
	self assert: range upper equals: 'c"d)'.
	self assert: range includesLower.
	self assert: range includesUpper
]
