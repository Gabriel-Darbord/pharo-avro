"
I read the fields in the order of the writer, and put them where the reader has them. I skip what the reader does not know, and take the default for what the writer did not know.

types and targets have an element for each field of the writer: what reads or skips it, and its position in the record of the reader, or 0.

```
| writer reader |
writer := AvroSchema fromString: '{""type"":""record"",""name"":""Point"",""fields"":[{""name"":""x"",""type"":""int""},{""name"":""y"",""type"":""int""}]}'.
reader := AvroSchema fromString: '{""type"":""record"",""name"":""Point"",""fields"":[{""name"":""y"",""type"":""int""},{""name"":""z"",""type"":""int"",""default"":0}]}'.
(reader readerOf: writer) decode: #[ 2 4 ]
```
"
Class {
	#name : 'AvroResolvedRecord',
	#superclass : 'AvroResolvedSchema',
	#instVars : [
		'types',
		'targets',
		'defaults',
		'template',
		'freeFields'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'initialization' }
AvroResolvedRecord >> addDefaultOf: aReaderField [
	"A value that nobody can change is shared by all records. Any other is read again for each one."

	| value index |
	value := aReaderField defaultValue.
	index := readerSchema indexOfFieldNamed: aReaderField name.
	(self isShared: value of: aReaderField)
		ifTrue: [ template at: index put: value ]
		ifFalse: [ defaults := defaults copyWith: index ]
]

{ #category : 'reading' }
AvroResolvedRecord >> freeFields [
	"How many fields have no byte of their own. Those that only the reader has count when the writer has no byte at all: an array can claim any number of such records."

	^ freeFields ifNil: [
			  freeFields := writerSchema minimumSize = 0
				                ifTrue: [ writerSchema freeFields max: template size ]
				                ifFalse: [ writerSchema freeFields ] ]
]

{ #category : 'private' }
AvroResolvedRecord >> isShared: aValue of: aField [

	aValue ifNil: [ ^ true ].
	^ aField type isUnion not and: [ aValue isNumber or: [ aValue isSymbol or: [ aValue isKindOf: Boolean ] ] ]
]

{ #category : 'printing' }
AvroResolvedRecord >> printPlace: anIndex on: aStream [

	writerSchema printPlace: anIndex on: aStream
]

{ #category : 'initialization' }
AvroResolvedRecord >> read: aWriterField with: aSchema into: aReaderField [

	| index |
	index := writerSchema indexOfFieldNamed: aWriterField name.
	types at: index put: aSchema.
	targets at: index put: (readerSchema indexOfFieldNamed: aReaderField name)
]

{ #category : 'reading' }
AvroResolvedRecord >> readPlainFrom: aDecoder [

	| values |
	incompatibilities ifNotNil: [ ^ self failIn: aDecoder ].
	aDecoder enter: self.
	aDecoder countFreeValues: self freeFields.
	values := template copy.
	1 to: types size do: [ :index |
			| target |
			aDecoder place: index.
			target := targets at: index.
			target = 0
				ifTrue: [ (types at: index) skipIn: aDecoder ]
				ifFalse: [ values at: target put: ((types at: index) readFrom: aDecoder) ] ].
	defaults do: [ :index | values at: index put: (aDecoder readDefaultOf: (readerSchema fields at: index)) ].
	aDecoder leave.
	^ aDecoder recordOf: readerSchema values: values
]

{ #category : 'initialization' }
AvroResolvedRecord >> setWriter: aWriterSchema reader: aReaderSchema [

	super setWriter: aWriterSchema reader: aReaderSchema.
	types := aWriterSchema fields collect: [ :each | each type ].
	targets := Array new: types size withAll: 0.
	template := Array new: aReaderSchema fields size.
	defaults := #(  )
]
