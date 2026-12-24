"
I test the logical types: their objects in Pharo, their bytes, and what they refuse.
"
Class {
	#name : 'AvroLogicalTypeTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Binary',
	#package : 'Avro-Tests',
	#tag : 'Binary'
}

{ #category : 'helpers' }
AvroLogicalTypeTest >> assert: aValue in: aString hasBytes: aHexString [
	"The value is written as these bytes, and they are read as the same value."

	| schema |
	schema := AvroSchema fromString: aString.
	self assert: (schema encode: aValue) hex equals: aHexString.
	self assert: (schema decode: (ByteArray readHexFrom: aHexString)) equals: aValue
]

{ #category : 'helpers' }
AvroLogicalTypeTest >> assertPlain: aString [

	self assert: (AvroSchema fromString: aString) logicalType isNil
]

{ #category : 'helpers' }
AvroLogicalTypeTest >> decimalWithPrecision: aPrecision scale: aScale [

	^ '\{"type":"bytes","logicalType":"decimal","precision":{1},"scale":{2}\}' format: {
			  aPrecision.
			  aScale }
]

{ #category : 'helpers' }
AvroLogicalTypeTest >> should: aBlock failWith: aString [

	self
		should: aBlock
		raise: AvroError
		whoseDescriptionIncludes: aString
		description: 'the error does not say: ' , aString
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testBigDecimal [

	| schema |
	schema := '{"type":"bytes","logicalType":"big-decimal"}'.
	self assert: 1.27s2 in: schema hasBytes: '06027f04'.
	self assert: -5 in: schema hasBytes: '0602fb00'.
	self assert: 1 / 8 in: schema hasBytes: '06027d06'.
	self should: [ (AvroSchema fromString: schema) encode: 1 / 3 ] failWith: 'decimal'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testBigDecimalOfManyBytesIsRefused [
	"What I write can be read again: the longest number, and not one bit more."

	| schema longest |
	schema := AvroSchema fromString: '{"type":"bytes","logicalType":"big-decimal"}'.
	longest := (1 bitShift: 420 * 8 - 1) - 1.
	self assert: (schema decode: (schema encode: longest)) equals: longest.
	self assert: (schema decode: (schema encode: longest negated - 1)) equals: longest negated - 1.
	self should: [ schema encode: longest + 1 ] failWith: '420 bytes'
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testDate [

	| schema |
	schema := '{"type":"int","logicalType":"date"}'.
	self assert: (Date year: 1970 month: 1 day: 1) in: schema hasBytes: '00'.
	self assert: (Date year: 1969 month: 12 day: 31) in: schema hasBytes: '01'.
	self assert: (Date year: 2026 month: 1 day: 31) in: schema hasBytes: '88c002'.
	self assert: ((AvroSchema fromString: schema) encode: 1) equals: #[ 2 ]
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testDatesInTheWholeRange [

	| schema |
	schema := AvroSchema fromString: '{"type":"int","logicalType":"date"}'.
	{
		((1 bitShift: 31) - 1).
		(1 bitShift: 31) negated.
		-719162.
		2932896 } do: [ :day |
			| bytes |
			bytes := schema encode: day.
			self assert: (schema encode: (schema decode: bytes)) equals: bytes ]
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testDecimalInBytes [

	| schema |
	schema := self decimalWithPrecision: 6 scale: 2.
	self assert: 0.00s2 in: schema hasBytes: '0200'.
	self assert: 1.27s2 in: schema hasBytes: '027f'.
	self assert: 1.28s2 in: schema hasBytes: '040080'.
	self assert: -1.28s2 in: schema hasBytes: '0280'.
	self assert: -1.29s2 in: schema hasBytes: '04ff7f'.
	self assert: ((AvroSchema fromString: schema) decode: #[ 2 127 ]) printString equals: '1.27s2'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testDecimalInFixed [

	| schema |
	schema := '{"type":"fixed","name":"D","size":3,"logicalType":"decimal","precision":5,"scale":1}'.
	self assert: -0.1s1 in: schema hasBytes: 'ffffff'.
	self assert: 9999.9s1 in: schema hasBytes: '01869f'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testDecimalOfManyBytesIsRefused [

	| bytes |
	bytes := (AvroSchema fromString: '"bytes"') encode: (ByteArray new: 100000 withAll: 1).
	self should: [ (AvroSchema fromString: (self decimalWithPrecision: 4 scale: 2)) decode: bytes ] failWith: '100000 bytes'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testDecimalOfNoBytesIsZero [

	self assert: ((AvroSchema fromString: (self decimalWithPrecision: 4 scale: 2)) decode: #[ 0 ]) equals: 0
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testDecimalTakesExactNumbers [

	| schema |
	schema := AvroSchema fromString: (self decimalWithPrecision: 4 scale: 2).
	self assert: (schema decode: (schema encode: 3)) equals: 3.
	self assert: (schema decode: (schema encode: 1 / 4)) equals: 1 / 4.
	self should: [ schema encode: 1 / 3 ] failWith: '2 digits after the point'.
	self should: [ schema encode: 1.234s3 ] failWith: '2 digits after the point'.
	self should: [ schema encode: 100 ] failWith: '4 digits'.
	self should: [ schema encode: 1.5 ] failWith: 'not exact'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testDecimalTakesPlainBytes [

	| schema |
	schema := AvroSchema fromString: (self decimalWithPrecision: 4 scale: 2).
	self assert: (schema encode: #[ 1 0 ]) equals: #[ 4 1 0 ]
]

{ #category : 'tests' }
AvroLogicalTypeTest >> testDuration [

	| schema |
	schema := '{"type":"fixed","name":"Span","size":12,"logicalType":"duration"}'.
	self assert: (AvroDuration months: 1 days: 256 milliseconds: 16rFFFFFFFF) in: schema hasBytes: '0100000000010000ffffffff'.
	self should: [ (AvroSchema fromString: schema) encode: (AvroDuration months: -1 days: 0 milliseconds: 0) ] failWith: '32 bits'
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testLocalTimestampLeavesOutTheOffset [

	| schema noonInParis |
	schema := AvroSchema fromString: '{"type":"long","logicalType":"local-timestamp-millis"}'.
	noonInParis := DateAndTime
		               year: 1970
		               month: 1
		               day: 1
		               hour: 12
		               minute: 0
		               second: 0
		               offset: 1 hours.
	self assert: (schema decode: (schema encode: noonInParis)) equals: (DateAndTime
			 year: 1970
			 month: 1
			 day: 1
			 hour: 12
			 minute: 0
			 second: 0
			 offset: 0 hours).
	self assert: (schema encode: 43200000) equals: (schema encode: noonInParis)
]

{ #category : 'tests - resolution' }
AvroLogicalTypeTest >> testReaderWithAnotherScaleIsRefused [

	| writer reader |
	writer := AvroSchema fromString: (self decimalWithPrecision: 4 scale: 2).
	reader := AvroSchema fromString: (self decimalWithPrecision: 4 scale: 1).
	self deny: (reader canRead: writer).
	self assert: (reader incompatibilitiesWith: writer) first kind equals: #decimal
]

{ #category : 'tests - resolution' }
AvroLogicalTypeTest >> testReaderWithAnotherUnit [

	| writer reader moment |
	writer := AvroSchema fromString: '{"type":"long","logicalType":"timestamp-millis"}'.
	reader := AvroSchema fromString: '{"type":"long","logicalType":"timestamp-micros"}'.
	moment := DateAndTime
		          year: 2026
		          month: 1
		          day: 31
		          hour: 1
		          minute: 2
		          second: 3
		          offset: 0 hours.
	self assert: (reader decode: (writer encode: moment) writtenWith: writer) equals: moment
]

{ #category : 'tests - resolution' }
AvroLogicalTypeTest >> testReaderWithoutTheTypeAnswersPlainValues [

	| writer |
	writer := AvroSchema fromString: '{"type":"int","logicalType":"date"}'.
	self
		assert: ((AvroSchema fromString: '"int"') decode: (writer encode: (Date year: 1970 month: 1 day: 3)) writtenWith: writer)
		equals: 2
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testTime [

	| time |
	time := Time seconds: 3723 nanoSeconds: 4000000.
	self assert: time in: '{"type":"int","logicalType":"time-millis"}' hasBytes: 'f8bbc603'.
	self assert: time in: '{"type":"long","logicalType":"time-micros"}' hasBytes: 'c0a1c4de1b'.
	self assertPlain: '{"type":"int","logicalType":"time-micros"}'
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testTimeOutsideTheDayIsRefused [

	| schema |
	schema := AvroSchema fromString: '{"type":"int","logicalType":"time-millis"}'.
	self should: [ schema decode: #[ 1 ] ] failWith: '-1 is no time of the day'.
	self should: [ schema decode: (schema encode: 86400000) ] failWith: 'no time of the day'
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testTimestamp [

	| moment |
	moment := DateAndTime
		          year: 1970
		          month: 1
		          day: 1
		          hour: 2
		          minute: 0
		          second: 1
		          offset: 2 hours.
	self assert: moment in: '{"type":"long","logicalType":"timestamp-millis"}' hasBytes: 'd00f'.
	self assert: moment in: '{"type":"long","logicalType":"timestamp-micros"}' hasBytes: '80897a'.
	self assert: moment in: '{"type":"long","logicalType":"timestamp-nanos"}' hasBytes: '80a8d6b907'
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testTimestampBeforeTheEpoch [

	| schema moment |
	schema := AvroSchema fromString: '{"type":"long","logicalType":"timestamp-millis"}'.
	moment := schema decode: #[ 1 ].
	self assert: moment equals: (DateAndTime
			 year: 1969
			 month: 12
			 day: 31
			 hour: 23
			 minute: 59
			 second: 59
			 nanoSecond: 999000000
			 offset: 0 hours).
	self assert: (schema encode: moment) equals: #[ 1 ]
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testTimestampCutsOffWhatIsSmaller [

	| schema moment |
	schema := AvroSchema fromString: '{"type":"long","logicalType":"timestamp-millis"}'.
	moment := DateAndTime
		          year: 1970
		          month: 1
		          day: 1
		          hour: 0
		          minute: 0
		          second: 0
		          nanoSecond: 1999999
		          offset: 0 hours.
	self assert: (schema encode: moment) equals: #[ 2 ]
]

{ #category : 'tests - time' }
AvroLogicalTypeTest >> testTimestampsInTheWholeRange [

	#( 'millis' 'micros' 'nanos' ) do: [ :unit |
			| schema |
			schema := AvroSchema fromString: ('\{"type":"long","logicalType":"timestamp-{1}"\}' format: { unit }).
			{
				((1 bitShift: 63) - 1).
				(1 bitShift: 63) negated.
				-1.
				1767225600123456789 } do: [ :number |
					| bytes |
					bytes := schema encode: number.
					self assert: (schema encode: (schema decode: bytes)) equals: bytes ] ]
]

{ #category : 'tests' }
AvroLogicalTypeTest >> testUnionFindsTheBranch [

	| schema date |
	schema := AvroSchema fromString:
		          '["null","string",{"type":"int","logicalType":"date"},{"type":"long","logicalType":"timestamp-micros"},{"type":"bytes","logicalType":"decimal","precision":9,"scale":2}]'.
	date := Date year: 2026 month: 1 day: 31.
	{
		nil.
		'text'.
		date.
		1.25s2.
		DateAndTime unixEpoch } do: [ :each | self assert: (schema decode: (schema encode: each)) equals: each ]
]

{ #category : 'tests' }
AvroLogicalTypeTest >> testUnknownTypeIsPlain [

	| schema |
	schema := AvroSchema fromString: '{"type":"string","logicalType":"colour"}'.
	self assert: schema logicalType isNil.
	self assert: (schema decode: (schema encode: 'red')) equals: 'red'.
	self assertPlain: '{"type":"string","logicalType":7}'
]

{ #category : 'tests' }
AvroLogicalTypeTest >> testUuidInFixed [

	self
		assert: (UUID fromString: '570feebe-2bbc-4937-98df-285944e1dbbd')
		in: '{"type":"fixed","name":"U","size":16,"logicalType":"uuid"}'
		hasBytes: '570feebe2bbc493798df285944e1dbbd'.
	self assertPlain: '{"type":"fixed","name":"U","size":15,"logicalType":"uuid"}'
]

{ #category : 'tests' }
AvroLogicalTypeTest >> testUuidInString [

	| schema uuid |
	schema := AvroSchema fromString: '{"type":"string","logicalType":"uuid"}'.
	uuid := UUID fromString: '570feebe-2bbc-4937-98df-285944e1dbbd'.
	self assert: (schema decode: (schema encode: uuid)) equals: uuid.
	self assert: (schema decode: (schema encode: '570FEEBE2BBC493798DF285944E1DBBD')) equals: uuid.
	self should: [ schema encode: 'no uuid' ] failWith: 'a UUID'.
	self should: [ schema decode: ((AvroSchema fromString: '"string"') encode: 'no uuid') ] failWith: 'no UUID'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testWrongBigDecimalIsRefused [

	| schema |
	schema := AvroSchema fromString: '{"type":"bytes","logicalType":"big-decimal"}'.
	self should: [ schema decode: #[ 0 ] ] failWith: 'no big-decimal'.
	self should: [ schema decode: #[ 14 2 1 254 255 255 255 15 ] ] failWith: 'scale'.
	self should: [ schema decode: #[ 6 2 1 1 ] ] failWith: 'scale'
]

{ #category : 'tests - decimal' }
AvroLogicalTypeTest >> testWrongDecimalsArePlain [

	self assertPlain: '{"type":"bytes","logicalType":"decimal"}'.
	self assertPlain: (self decimalWithPrecision: 0 scale: 0).
	self assertPlain: (self decimalWithPrecision: 2 scale: 3).
	self assertPlain: (self decimalWithPrecision: 2 scale: -1).
	self assertPlain: (self decimalWithPrecision: 1000000000 scale: 0).
	self assertPlain: '{"type":"string","logicalType":"decimal","precision":4}'.
	self assertPlain: '{"type":"fixed","name":"D","size":2,"logicalType":"decimal","precision":5}'
]
