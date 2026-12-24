"
I test how values are written as JSON text.
"
Class {
	#name : 'AvroJsonWriterTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Schemas',
	#package : 'Avro-Tests',
	#tag : 'Schemas'
}

{ #category : 'tests' }
AvroJsonWriterTest >> testNumbersThatJsonHasNotBecomeStrings [

	self
		assert: (AvroJsonWriter print: {
					 Float nan.
					 Float infinity.
					 Float negativeInfinity })
		equals: '["NaN","Infinity","-Infinity"]'
]

{ #category : 'tests' }
AvroJsonWriterTest >> testOtherObjectsAreRefused [

	self should: [ AvroJsonWriter print: Object new ] raise: AvroError
]

{ #category : 'tests' }
AvroJsonWriterTest >> testPrettyPrint [

	self
		assert: (AvroJsonWriter prettyPrint: (OrderedDictionary with: 'a' -> #( 1 2 ) with: 'b' -> #(  )))
		equals: (String lf join: #( '{' '  "a": [' '    1,' '    2' '  ],' '  "b": []' '}' ))
]

{ #category : 'tests' }
AvroJsonWriterTest >> testStringsAreEscaped [

	| accented |
	accented := String with: (Character value: 233).
	self
		assert: (AvroJsonWriter print: 'a"b\c' , String lf , String tab , (String with: (Character value: 1)))
		equals: '"a\"b\\c\n\t\u0001"'.
	self assert: (AvroJsonWriter print: accented) equals: ('"{1}"' format: { accented })
]

{ #category : 'tests' }
AvroJsonWriterTest >> testValues [

	self assert: (AvroJsonWriter print: nil) equals: 'null'.
	self assert: (AvroJsonWriter print: #( true false 12 -1.5 1.0e100 )) equals: '[true,false,12,-1.5,1.0e100]'.
	self assert: (AvroJsonWriter print: OrderedDictionary new) equals: '{}'.
	self assert: (AvroJsonWriter print: (OrderedDictionary with: 'b' -> #(  ) with: 'a' -> #symbol)) equals: '{"b":[],"a":"symbol"}'
]
