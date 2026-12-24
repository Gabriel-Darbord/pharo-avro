"
I describe the type of a value. I am made from the JSON text of a schema, and I read, write, compare and print.

```
| schema bytes |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""User"",""fields"":[
	{""name"":""name"",""type"":""string""},
	{""name"":""age"",""type"":[""null"",""int""]}]}'.
bytes := schema encode: { 'name' -> 'Ada'. 'age' -> 36 } asDictionary.
schema decode: bytes
```

My subclasses are the types of the specification. Each one says what its value is in Pharo:

| Avro | Pharo, when read | also accepted when written |
| --- | --- | --- |
| null | nil | |
| boolean | true, false | |
| int, long | Integer | |
| float, double | Float | Integer, Fraction, ScaledDecimal |
| bytes, fixed | ByteArray | |
| string | String | Symbol |
| enum | Symbol | String |
| array | Array | any other ordered collection, but no String and no ByteArray |
| map | Dictionary with String keys | Dictionary with Symbol keys |
| record | AvroRecord | Dictionary with the names of the fields, or an object with an AvroMapping |
| union | the value of its branch | AvroBranch, which names the branch |

Do not change me after I was made: other objects keep me, and I keep what I computed.
"
Class {
	#name : 'AvroSchema',
	#superclass : 'Object',
	#instVars : [
		'logicalType',
		'attributes',
		'fingerprint'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'instance creation' }
AvroSchema class >> fromFile: aFileReference [

	^ self fromString: aFileReference contents
]

{ #category : 'instance creation' }
AvroSchema class >> fromJson: aValue [
	"Answer the schema for JSON values: strings, arrays and dictionaries."

	^ self fromString: (AvroJsonWriter print: aValue)
]

{ #category : 'instance creation' }
AvroSchema class >> fromString: aString [
	"Answer the schema whose JSON text is given. Signal an AvroJsonError if it is not JSON, and an AvroSchemaError if it is not a schema."

	^ AvroSchemaParser new parseString: aString
]

{ #category : 'accessing' }
AvroSchema class >> primitiveNamed: aString [
	"Answer the class of the primitive type with that name, or nil."

	^ AvroPrimitiveSchema subclasses detect: [ :each | each typeName = aString ] ifNone: [ nil ]
]

{ #category : 'accessing' }
AvroSchema class >> typeName [
	"The name of the type in a schema, or nil for an abstract class."

	^ nil
]

{ #category : 'comparing' }
AvroSchema >> = anObject [
	"Two schemas are equal when they print the same text. The canonical forms are compared with hasSameCanonicalFormAs:."

	self == anObject ifTrue: [ ^ true ].
	^ self class = anObject class and: [ self fingerprint = anObject fingerprint and: [ self jsonString = anObject jsonString ] ]
]

{ #category : 'enumerating' }
AvroSchema >> allSchemasDo: aBlock [
	"Evaluate the block with me and with each schema that I contain, once each."

	| seen pending |
	seen := IdentitySet with: self.
	pending := OrderedCollection with: self.
	[ pending isEmpty ] whileFalse: [
			| schema |
			schema := pending removeFirst.
			aBlock value: schema.
			schema children do: [ :each |
					(seen includes: each) ifFalse: [
							seen add: each.
							pending add: each ] ] ]
]

{ #category : 'converting' }
AvroSchema >> asJson [
	"Answer my text as JSON values: strings, arrays and dictionaries."

	^ AvroSchemaPrinter new jsonOf: self
]

{ #category : 'accessing' }
AvroSchema >> attributes [
	"The attributes in my JSON text that my type does not define, in their order."

	^ attributes ifNil: [ OrderedDictionary new ]
]

{ #category : 'accessing' }
AvroSchema >> attributes: aDictionary [

	attributes := aDictionary ifNotEmpty: [ aDictionary ] ifEmpty: [ nil ]
]

{ #category : 'accessing' }
AvroSchema >> branchName [
	"The name that says that a value of a union is mine."

	^ self typeName
]

{ #category : 'JSON data' }
AvroSchema >> bytesFromJson: aJsonValue [
	"Answer the bytes of a value of mine whose JSON form is given."

	^ AvroJsonDataEncoder new
		  encodeJson: aJsonValue as: self;
		  contents
]

{ #category : 'resolving' }
AvroSchema >> canRead: aSchema [
	"Say whether I can read all data that is written with the other schema."

	^ (self incompatibilitiesWith: aSchema) isEmpty
]

{ #category : 'canonical form' }
AvroSchema >> canonicalForm [
	"Answer the Parsing Canonical Form: the text without all that does not change how data is read. Two schemas with the same canonical form read the same bytes in the same way."

	^ AvroJsonWriter print: (AvroCanonicalPrinter new jsonOf: self)
]

{ #category : 'enumerating' }
AvroSchema >> children [
	"The schemas that I use directly."

	^ #(  )
]

{ #category : 'binary data' }
AvroSchema >> decode: aByteArray [
	"Answer the value whose bytes are given, all of them. Signal an AvroDecodeError if they are not one value of mine."

	| decoder value |
	decoder := AvroDecoder on: aByteArray.
	value := decoder decode: self.
	decoder checkAtEnd.
	^ value
]

{ #category : 'resolving' }
AvroSchema >> decode: aByteArray writtenWith: aSchema [
	"Answer the value as one of mine. For many values, ask readerOf: once."

	^ (self readerOf: aSchema) decode: aByteArray
]

{ #category : 'JSON data' }
AvroSchema >> decodeJson: aString [
	"Answer the value whose JSON text is given."

	^ self decode: (self bytesFromJson: ((AvroJsonReader on: aString)
				    acceptsNonFinite: true;
				    parse))
]

{ #category : 'binary data' }
AvroSchema >> encode: aValue [
	"Answer the bytes of the value. Signal an AvroEncodeError if it is not a value of mine."

	^ AvroEncoder new
		  encode: aValue as: self;
		  contents
]

{ #category : 'messages' }
AvroSchema >> encodeFramed: aValue id: anInteger [
	"Answer the value as schema registries want it in a message of Kafka: with the number that the registry gave to me."

	^ self frame: (self encode: aValue) id: anInteger
]

{ #category : 'JSON data' }
AvroSchema >> encodeJson: aValue [
	"Answer the value as JSON text."

	^ AvroJsonWriter print: (self jsonFromBytes: (self encode: aValue))
]

{ #category : 'messages' }
AvroSchema >> encodeMessage: aValue [
	"Answer the value as a single object: with a marker and my fingerprint before it. An AvroSchemaStore reads it."

	^ self messageWith: (self encode: aValue)
]

{ #category : 'canonical form' }
AvroSchema >> fingerprint [
	"Answer the CRC-64-AVRO fingerprint of my canonical form, as an integer of 64 bits with a sign."

	^ fingerprint ifNil: [
			  | unsigned |
			  unsigned := AvroRabinFingerprint of: self canonicalForm utf8Encoded.
			  fingerprint := unsigned >= (1 bitShift: 63)
				                 ifTrue: [ unsigned - (1 bitShift: 64) ]
				                 ifFalse: [ unsigned ] ]
]

{ #category : 'canonical form' }
AvroSchema >> fingerprintBytes [
	"Answer the CRC-64-AVRO fingerprint as eight bytes, the lowest first, which is how messages have it."

	| bytes |
	bytes := ByteArray new: 8.
	bytes int64AtOffset: 0 put: self fingerprint.
	^ bytes
]

{ #category : 'messages' }
AvroSchema >> frame: aByteArray id: anInteger [
	"Answer the bytes of a value of mine with the header of a schema registry."

	| header |
	(anInteger between: 0 and: 16rFFFFFFFF) ifFalse: [
		^ AvroEncodeError signal: ('{1} is no number of a schema: it has to fit into 32 bits' format: { anInteger }) at: nil ].
	header := ByteArray new: 5.
	1 to: 4 do: [ :index | header at: index + 1 put: (anInteger byteAt: 5 - index) ].
	^ header , (self withoutFrameLength: aByteArray)
]

{ #category : 'comparing' }
AvroSchema >> hasSameCanonicalFormAs: aSchema [
	"Say whether both schemas read the same bytes in the same way."

	^ self canonicalForm = aSchema canonicalForm
]

{ #category : 'comparing' }
AvroSchema >> hasSameLogicalTypesAs: aSchema [
	"Say whether the same objects become the same bytes with both of us. The canonical form does not tell this: it has no logical types."

	| mine others |
	mine := OrderedCollection new.
	self allSchemasDo: [ :each | mine add: each logicalType ].
	others := OrderedCollection new.
	aSchema allSchemasDo: [ :each | others add: each logicalType ].
	^ mine size = others size and: [
			  (1 to: mine size) allSatisfy: [ :index |
					  (mine at: index)
						  ifNil: [ (others at: index) isNil ]
						  ifNotNil: [ :type | (others at: index) isNotNil and: [ type hasSameUnitAs: (others at: index) ] ] ] ]
]

{ #category : 'comparing' }
AvroSchema >> hash [

	^ self fingerprint hash
]

{ #category : 'resolving' }
AvroSchema >> incompatibilitiesWith: aSchema [
	"Answer all reasons why I cannot read some data that is written with the other schema. An equal schema has none, because its data is read as it is."

	self = aSchema ifTrue: [ ^ #(  ) ].
	^ AvroResolver new
		  resolve: aSchema for: self;
		  incompatibilities
]

{ #category : 'testing' }
AvroSchema >> isNamed [

	^ false
]

{ #category : 'testing' }
AvroSchema >> isNull [

	^ false
]

{ #category : 'resolving' }
AvroSchema >> isPromotedTo: aReaderSchema [
	"Say whether a reader can take my values as values of a larger type."

	^ false
]

{ #category : 'testing' }
AvroSchema >> isReadable [

	^ true
]

{ #category : 'testing' }
AvroSchema >> isRecord [

	^ false
]

{ #category : 'testing' }
AvroSchema >> isUnion [

	^ false
]

{ #category : 'JSON data' }
AvroSchema >> jsonFromBytes: aByteArray [
	"Answer the JSON form of a value of mine whose bytes are given: strings, numbers, arrays and dictionaries."

	| decoder json |
	decoder := AvroDecoder on: aByteArray.
	json := decoder decodeJson: self.
	decoder checkAtEnd.
	^ json
]

{ #category : 'converting' }
AvroSchema >> jsonString [
	"Answer my text on one line. It has all that I know, also the documentation and the defaults."

	^ AvroJsonWriter print: self asJson
]

{ #category : 'converting' }
AvroSchema >> jsonWith: aPrinter [
	"Send the printer the message for my type."

	^ self subclassResponsibility
]

{ #category : 'resolving' }
AvroSchema >> logicalConflictWith: aWriterSchema [
	"Answer why the logical types make it impossible to read the data, or nil."

	| type writerType |
	type := logicalType ifNil: [ ^ nil ].
	writerType := aWriterSchema logicalType ifNil: [ ^ nil ].
	^ type conflictWith: writerType
]

{ #category : 'accessing' }
AvroSchema >> logicalType [
	"How the values of my type become more precise objects, such as a Date. It is nil if I have none, and if it is unknown or not valid."

	^ logicalType
]

{ #category : 'accessing' }
AvroSchema >> logicalType: aLogicalType [

	logicalType := aLogicalType
]

{ #category : 'resolving' }
AvroSchema >> matches: aWriterSchema [
	"Say whether the types match as the specification says, without a look at the fields of records or the symbols of enums. None of us is a union."

	^ self class = aWriterSchema class
]

{ #category : 'resolving' }
AvroSchema >> matchesOrIsUnion: aWriterSchema [

	^ self isUnion or: [ aWriterSchema isUnion or: [ self matches: aWriterSchema ] ]
]

{ #category : 'canonical form' }
AvroSchema >> md5Fingerprint [

	^ MD5 hashMessage: self canonicalForm utf8Encoded
]

{ #category : 'messages' }
AvroSchema >> messageWith: aByteArray [
	"Answer the bytes of a value of mine with the header of a single object."

	^ AvroSchemaStore marker , self fingerprintBytes , aByteArray
]

{ #category : 'reading' }
AvroSchema >> minimumSize [
	"The number of bytes that each value of mine has at least."

	^ self subclassResponsibility
]

{ #category : 'writing' }
AvroSchema >> plainRankOf: aValue in: anEncoder [

	^ self subclassResponsibility
]

{ #category : 'converting' }
AvroSchema >> prettyJsonString [

	^ AvroJsonWriter prettyPrint: self asJson
]

{ #category : 'printing' }
AvroSchema >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self branchName;
		nextPut: $)
]

{ #category : 'resolving' }
AvroSchema >> promote: aValue [
	"Answer a value of a smaller type as one of mine."

	^ aValue
]

{ #category : 'writing' }
AvroSchema >> rankOf: aValue in: anEncoder [
	"Say how well the value fits me, for the choice of a branch: 4 when it is what I read, down to 1 when it is converted with a loss, and 0 when it does not fit. Only the outside of a value with parts is looked at."

	| rank |
	logicalType ifNil: [ ^ self plainRankOf: aValue in: anEncoder ].
	(logicalType accepts: aValue) ifTrue: [ ^ 4 ].
	rank := self plainRankOf: aValue in: anEncoder.
	^ rank = 0
		  ifTrue: [ 0 ]
		  ifFalse: [ rank - 2 max: 1 ]
]

{ #category : 'reading' }
AvroSchema >> readFrom: aDecoder [
	"Answer the next value of the decoder."

	^ logicalType
		  ifNil: [ self readPlainFrom: aDecoder ]
		  ifNotNil: [ logicalType valueFor: (self readPlainFrom: aDecoder) in: aDecoder ]
]

{ #category : 'reading' }
AvroSchema >> readJsonFrom: aDecoder [
	"Answer the next value in its JSON form."

	^ self readPlainFrom: aDecoder
]

{ #category : 'reading' }
AvroSchema >> readPlainFrom: aDecoder [
	"Answer the next value without the logical type."

	^ self subclassResponsibility
]

{ #category : 'resolving' }
AvroSchema >> readerOf: aSchema [
	"Answer a schema that reads data written with the other schema, and answers values of mine. Keep it when there is more than one value to read. Signal an AvroResolutionError when none of its values can become one of mine. When both schemas are equal there is nothing to compare, and each value of a union keeps its type."

	| reader |
	self = aSchema ifTrue: [ ^ self ].
	reader := AvroResolver new resolve: aSchema for: self.
	^ reader isReadable
		  ifTrue: [ reader ]
		  ifFalse: [ AvroResolutionError signalAll: reader incompatibilities at: nil ]
]

{ #category : 'resolving' }
AvroSchema >> resolve: aWriterSchema with: aResolver [
	"Tell the resolver of which type I am."

	^ self subclassResponsibility
]

{ #category : 'canonical form' }
AvroSchema >> sha256Fingerprint [

	^ SHA256 hashMessage: self canonicalForm utf8Encoded
]

{ #category : 'reading' }
AvroSchema >> skipIn: aDecoder [
	"Go over the next value of the decoder."

	self subclassResponsibility
]

{ #category : 'messages' }
AvroSchema >> startFrame: aMessage with: aDecoder [
	"Make the decoder ready for the value in a message that has the header of a schema registry."

	aDecoder on: aMessage from: 6 to: aMessage size
]

{ #category : 'accessing' }
AvroSchema >> typeName [
	"The name of my type in the specification, such as 'int' or 'record'."

	^ self class typeName
]

{ #category : 'enumerating' }
AvroSchema >> typeNamed: aFullName [
	"Answer the record, enum or fixed with that name in me, or nil."

	self allSchemasDo: [ :each | (each isNamed and: [ each fullName = aFullName ]) ifTrue: [ ^ each ] ].
	^ nil
]

{ #category : 'resolving' }
AvroSchema >> withLogicalType: aLogicalType [
	"Answer a schema that reads the same bytes with another logical type."

	^ logicalType == aLogicalType
		  ifTrue: [ self ]
		  ifFalse: [
				  self copy
					  logicalType: aLogicalType;
					  yourself ]
]

{ #category : 'messages' }
AvroSchema >> withoutFrameLength: aByteArray [
	"Answer the bytes of a value of mine as a frame has them. Only bytes are different there."

	^ aByteArray
]

{ #category : 'accessing' }
AvroSchema >> withoutLogicalTypes [
	"Answer a copy of me that reads and writes the plain values of all types."

	^ AvroSchemaParser new
		  beLenient;
		  ignoreLogicalTypes;
		  parseString: self jsonString
]

{ #category : 'writing' }
AvroSchema >> write: aValue on: anEncoder [

	logicalType ifNil: [ ^ self writePlain: aValue on: anEncoder ].
	self writePlain: (logicalType plainValueFor: aValue in: anEncoder) on: anEncoder
]

{ #category : 'writing' }
AvroSchema >> writeJson: aJsonValue on: anEncoder [
	"Write the value whose JSON form is given."

	self writePlain: aJsonValue on: anEncoder
]

{ #category : 'writing' }
AvroSchema >> writePlain: aValue on: anEncoder [

	self subclassResponsibility
]
