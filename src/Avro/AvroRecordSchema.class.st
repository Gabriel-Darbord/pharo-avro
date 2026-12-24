"
My values have one value for each of my fields, in their order. I read them as AvroRecords.

```
| schema |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""Point"",""fields"":[
	{""name"":""x"",""type"":""int""},
	{""name"":""y"",""type"":""int"",""default"":0}]}'.
(schema newRecord at: 'x' put: 3; yourself) at: 'y'
```
"
Class {
	#name : 'AvroRecordSchema',
	#superclass : 'AvroNamedSchema',
	#instVars : [
		'fields',
		'indexes',
		'isError',
		'minimumSize',
		'freeFields'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroRecordSchema class >> typeName [
	^ 'record'
]

{ #category : 'enumerating' }
AvroRecordSchema >> children [

	^ fields collect: [ :each | each type ]
]

{ #category : 'accessing' }
AvroRecordSchema >> fieldNamed: aString [
	"Answer the field, or nil."

	| index |
	index := self indexOfFieldNamed: aString.
	^ index = 0 ifFalse: [ fields at: index ]
]

{ #category : 'accessing' }
AvroRecordSchema >> fieldNames [

	^ fields collect: [ :each | each name ]
]

{ #category : 'accessing' }
AvroRecordSchema >> fields [

	^ fields
]

{ #category : 'accessing' }
AvroRecordSchema >> fields: anArray [

	fields := anArray.
	indexes := Dictionary new: anArray size.
	anArray withIndexDo: [ :each :index | indexes at: each name put: index ]
]

{ #category : 'reading' }
AvroRecordSchema >> freeFields [
	"How many of my fields have no byte of their own. A record without bytes counts as one at least, because an array can claim any number of them."

	^ freeFields ifNil: [
			  | size |
			  size := self minimumSize.
			  freeFields := fields size - size max: (size = 0
					                 ifTrue: [ 1 ]
					                 ifFalse: [ 0 ]) ]
]

{ #category : 'testing' }
AvroRecordSchema >> hasFieldsOf: aCollection [
	"Say whether my fields have these names, all of them and no others."

	^ aCollection size = fields size and: [ aCollection allSatisfy: [ :each | (self indexOfFieldNamed: each) > 0 ] ]
]

{ #category : 'accessing' }
AvroRecordSchema >> indexOfFieldNamed: aString [
	"Answer the position of the field, or 0."

	^ indexes at: aString ifAbsent: [ 0 ]
]

{ #category : 'initialization' }
AvroRecordSchema >> initialize [

	super initialize.
	fields := #(  ).
	isError := false
]

{ #category : 'testing' }
AvroRecordSchema >> isError [

	^ isError
]

{ #category : 'accessing' }
AvroRecordSchema >> isError: aBoolean [
	"The protocols of Avro call a record an error when a call can answer it instead of its result."

	isError := aBoolean
]

{ #category : 'testing' }
AvroRecordSchema >> isRecord [
	^ true
]

{ #category : 'converting' }
AvroRecordSchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfRecord: self
]

{ #category : 'reading' }
AvroRecordSchema >> minimumSize [
	"A record that contains itself without a union has no end. I count 0 for it when I meet it again, and reading it stops at the maximum depth."

	^ minimumSize ifNil: [
			  minimumSize := 0.
			  minimumSize := fields inject: 0 into: [ :sum :each | sum + each type minimumSize ] ]
]

{ #category : 'instance creation' }
AvroRecordSchema >> newRecord [
	"Answer a record in which the fields with a default have it, and the others are nil."

	^ AvroRecord schema: self values: (fields collect: [ :each | each hasDefault ifTrue: [ each defaultValue ] ])
]

{ #category : 'writing' }
AvroRecordSchema >> plainRankOf: aValue in: anEncoder [

	(anEncoder mappingOf: self) ifNotNil: [ :mapping |
			| rank |
			(rank := mapping rankOf: aValue) > 0 ifTrue: [ ^ rank ] ].
	(aValue isKindOf: AvroRecord) ifTrue: [
			aValue schema == self ifTrue: [ ^ 4 ].
			(self hasFieldsOf: aValue keys) ifFalse: [ ^ 0 ].
			^ aValue schema fullName = self fullName
				  ifTrue: [ 4 ]
				  ifFalse: [ 3 ] ].
	^ (aValue isDictionary and: [ self hasFieldsOf: aValue keys ])
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'printing' }
AvroRecordSchema >> printPlace: anIndex on: aStream [

	aStream
		nextPut: $.;
		nextPutAll: (fields at: anIndex) name
]

{ #category : 'reading' }
AvroRecordSchema >> readJsonFrom: aDecoder [

	| json |
	aDecoder enter: self.
	aDecoder countFreeValues: self freeFields.
	json := OrderedDictionary new: fields size.
	fields withIndexDo: [ :each :index |
			aDecoder place: index.
			json at: each name put: (each type readJsonFrom: aDecoder) ].
	aDecoder leave.
	^ json
]

{ #category : 'reading' }
AvroRecordSchema >> readPlainFrom: aDecoder [

	| values |
	aDecoder enter: self.
	aDecoder countFreeValues: self freeFields.
	values := Array new: fields size.
	1 to: values size do: [ :index |
			aDecoder place: index.
			values at: index put: ((fields at: index) type readFrom: aDecoder) ].
	aDecoder leave.
	^ aDecoder recordOf: self values: values
]

{ #category : 'resolving' }
AvroRecordSchema >> resolve: aWriterSchema with: aResolver [

	^ aResolver resolveRecord: aWriterSchema for: self
]

{ #category : 'reading' }
AvroRecordSchema >> skipIn: aDecoder [

	aDecoder enter: self.
	aDecoder countFreeValues: self freeFields.
	fields withIndexDo: [ :each :index |
			aDecoder place: index.
			each type skipIn: aDecoder ].
	aDecoder leave
]

{ #category : 'accessing' }
AvroRecordSchema >> typeName [

	^ isError
		  ifTrue: [ 'error' ]
		  ifFalse: [ super typeName ]
]

{ #category : 'writing' }
AvroRecordSchema >> valuesIn: aDictionary for: anEncoder [

	| values |
	values := fields collect: [ :each |
		          aDictionary at: each name ifAbsent: [ ^ anEncoder fail: ('the field "{1}" has no value' format: { each name }) ] ].
	aDictionary size = fields size ifFalse: [
			aDictionary keysDo: [ :key |
					(self indexOfFieldNamed: key) = 0 ifTrue: [
							^ anEncoder fail: ('the record {1} has no field {2}' format: {
										   self fullName.
										   key printString }) ] ] ].
	^ values
]

{ #category : 'writing' }
AvroRecordSchema >> valuesOf: aValue for: anEncoder [
	"Answer the values of my fields, in their order."

	(anEncoder mappingOf: self) ifNotNil: [ :mapping | (mapping rankOf: aValue) > 0 ifTrue: [ ^ mapping valuesOf: aValue ] ].
	(aValue isKindOf: AvroRecord) ifTrue: [
			^ aValue schema == self
				  ifTrue: [ aValue values ]
				  ifFalse: [ self valuesIn: aValue asDictionary for: anEncoder ] ].
	aValue isDictionary ifTrue: [ ^ self valuesIn: aValue for: anEncoder ].
	^ anEncoder fail: aValue isNot: 'a record: an AvroRecord, a Dictionary, or an object whose class has a mapping'
]

{ #category : 'writing' }
AvroRecordSchema >> writeJson: aJsonValue on: anEncoder [

	aJsonValue isDictionary ifFalse: [ ^ anEncoder fail: aJsonValue isNot: 'an object' ].
	aJsonValue keysDo: [ :key |
			(self indexOfFieldNamed: key) = 0 ifTrue: [
					^ anEncoder fail: ('the record {1} has no field {2}' format: {
								   self fullName.
								   key printString }) ] ].
	anEncoder enter: self.
	fields withIndexDo: [ :each :index |
			anEncoder place: index.
			aJsonValue
				at: each name
				ifPresent: [ :value | anEncoder encodeJson: value as: each type ]
				ifAbsent: [ anEncoder encodeMissingField: each ] ].
	anEncoder leave
]

{ #category : 'writing' }
AvroRecordSchema >> writePlain: aValue on: anEncoder [

	| values |
	anEncoder enter: self.
	values := self valuesOf: aValue for: anEncoder.
	1 to: fields size do: [ :index |
			anEncoder place: index.
			(fields at: index) type write: (values at: index) on: anEncoder ].
	anEncoder leave
]
