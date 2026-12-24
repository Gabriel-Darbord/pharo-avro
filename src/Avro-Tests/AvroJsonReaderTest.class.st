"
I test how JSON text is read, and which texts are refused.
"
Class {
	#name : 'AvroJsonReaderTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Schemas',
	#package : 'Avro-Tests',
	#tag : 'Schemas'
}

{ #category : 'helpers' }
AvroJsonReaderTest >> assert: aString failsAt: aColumn because: aReason [

	[ AvroJsonReader parse: aString ]
		on: AvroJsonError
		do: [ :error |
				self assert: error reason equals: aReason.
				^ self assert: error column equals: aColumn ].
	self fail: ('{1} was read' format: { aString })
]

{ #category : 'helpers' }
AvroJsonReaderTest >> assert: aString parsesTo: aValue [

	| value |
	value := AvroJsonReader parse: aString.
	self assert: value class equals: aValue class.
	self assert: value equals: aValue
]

{ #category : 'tests' }
AvroJsonReaderTest >> testArrays [

	self assert: '[]' parsesTo: #(  ).
	self assert: '[ 1 , [ 2 ], "3" ]' parsesTo: #( 1 #( 2 ) '3' )
]

{ #category : 'tests - errors' }
AvroJsonReaderTest >> testErrorKnowsItsLine [

	[ AvroJsonReader parse: '{' , String lf , '  "a": ?}' ]
		on: AvroJsonError
		do: [ :error |
				self assert: error line equals: 2.
				^ self assert: error messageText equals: 'line 2, column 8: a value cannot start with $?' ].
	self fail
]

{ #category : 'tests - errors' }
AvroJsonReaderTest >> testErrorsHaveTheirPlace [

	self assert: '' failsAt: 1 because: 'the text ends where a value should be'.
	self assert: '[1,]' failsAt: 4 because: 'a value cannot start with $]'.
	self assert: '[1' failsAt: 3 because: 'the text ends where $] should be'.
	self assert: '{"a" 1}' failsAt: 6 because: '$: was expected, not $1'.
	self assert: '{a:1}' failsAt: 2 because: 'the key of an object should be here, in double quotes'.
	self assert: '1 2' failsAt: 3 because: 'there is text after the end of the value'.
	self assert: 'nul' failsAt: 1 because: 'null was expected'.
	self assert: '01' failsAt: 1 because: 'a number cannot start with a zero that more digits follow'.
	self assert: '1.' failsAt: 3 because: 'a digit was expected'.
	self assert: '-' failsAt: 2 because: 'a digit was expected'
]

{ #category : 'tests - errors' }
AvroJsonReaderTest >> testErrorsInStrings [

	self assert: '"a' failsAt: 3 because: 'the text ends inside a string'.
	self assert: '"\x"' failsAt: 3 because: '$x cannot follow a backslash'.
	self assert: '"\u00g0"' failsAt: 6 because: 'four hexadecimal digits should follow \u'.
	self assert: '"' , String tab , '"' failsAt: 2 because: 'a string cannot contain a control character'.
	self assert: '"\ud83d"' failsAt: 8 because: 'half of a surrogate pair is not a character'
]

{ #category : 'tests' }
AvroJsonReaderTest >> testFloats [

	self assert: '1.0' parsesTo: 1.0.
	self assert: '1e2' parsesTo: 100.0.
	self assert: '-2.5E-1' parsesTo: -0.25.
	self assert: '0.1' parsesTo: 0.1.
	self assert: '1.7976931348623157e308' parsesTo: Float fmax.
	self assert: '4.9e-324' parsesTo: Float fmin.
	self assert: '1e-999999999999' parsesTo: 0.0
]

{ #category : 'tests' }
AvroJsonReaderTest >> testIntegers [

	self assert: '0' parsesTo: 0.
	self assert: '-12' parsesTo: -12.
	self assert: '9223372036854775808' parsesTo: 9223372036854775808
]

{ #category : 'tests' }
AvroJsonReaderTest >> testLastOfEqualKeysCounts [

	self assert: (AvroJsonReader parse: '{"a":1,"a":2}') equals: (OrderedDictionary with: 'a' -> 2)
]

{ #category : 'tests' }
AvroJsonReaderTest >> testNegativeZero [

	self assert: (AvroJsonReader parse: '-0.0') printString equals: '-0.0'
]

{ #category : 'tests' }
AvroJsonReaderTest >> testNonFiniteNumbersAreReadWhenAccepted [

	| reader |
	reader := AvroJsonReader on: '[NaN,Infinity,-Infinity]'.
	reader acceptsNonFinite: true.
	self
		assert: (reader parse collect: [ :each |
					 each isNaN
						 ifTrue: [ 'NaN' ]
						 ifFalse: [ each ] ])
		equals: {
				'NaN'.
				Float infinity.
				Float negativeInfinity }.
	self assert: '[NaN]' failsAt: 2 because: 'a value cannot start with $N'
]

{ #category : 'tests - limits' }
AvroJsonReaderTest >> testNumberThatIsTooLargeIsRefused [

	self assert: '1e999999999' failsAt: 1 because: 'the number is too large for 64 bits'.
	self assert: '[1.8e308]' failsAt: 2 because: 'the number is too large for 64 bits'
]

{ #category : 'tests - limits' }
AvroJsonReaderTest >> testNumberWithTooManyDigitsIsRefused [

	self assert: (String new: 1000000 withAll: $1) failsAt: 1 because: 'the number has more than 4096 characters'
]

{ #category : 'tests' }
AvroJsonReaderTest >> testObjectKeepsTheOrderOfItsKeys [

	self assert: (AvroJsonReader parse: '{"b":1, "a" : {}}') associations equals: {
			('b' -> 1).
			('a' -> OrderedDictionary new) }
]

{ #category : 'tests' }
AvroJsonReaderTest >> testStringWithSurrogatePair [

	self assert: (AvroJsonReader parse: '"\ud83d\ude00"') equals: (String with: (Character value: 16r1F600))
]

{ #category : 'tests' }
AvroJsonReaderTest >> testStrings [

	self assert: '""' parsesTo: ''.
	self assert: '"Ada"' parsesTo: 'Ada'.
	self assert: '"a\"b\\c\/d\u0041\n"' parsesTo: 'a"b\c/dA' , String lf
]

{ #category : 'tests - limits' }
AvroJsonReaderTest >> testValuesInsideEachOtherAreLimited [

	| text |
	text := String new: 1000000 withAll: $[.
	self assert: text failsAt: 501 because: 'there are more than 500 values inside each other'
]

{ #category : 'tests' }
AvroJsonReaderTest >> testWords [

	self assert: 'null' parsesTo: nil.
	self assert: ' true ' parsesTo: true.
	self assert: 'false' parsesTo: false
]
