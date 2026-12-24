"
I am the root of the schemas that read what another schema wrote. I know the schema of the writer, which says how the bytes are, and the schema of the reader, which says what the values are. I only read.

An AvroResolver makes me. When a value can never be read, I have the incompatibilities, and reading signals them.

```
((AvroSchema fromString: '""double""') readerOf: (AvroSchema fromString: '""int""')) decode: #[ 2 ]
```
"
Class {
	#name : 'AvroResolvedSchema',
	#superclass : 'AvroSchema',
	#instVars : [
		'writerSchema',
		'readerSchema',
		'incompatibilities'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'accessing' }
AvroResolvedSchema >> addIncompatibilities: aCollection [
	"The same record can be wrong for one reason in several places."

	incompatibilities := self incompatibilities , (aCollection reject: [ :each | self incompatibilities identityIncludes: each ])
]

{ #category : 'accessing' }
AvroResolvedSchema >> branchName [

	^ readerSchema branchName
]

{ #category : 'reading' }
AvroResolvedSchema >> failIn: aDecoder [

	^ AvroResolutionError signalAll: incompatibilities at: aDecoder place
]

{ #category : 'accessing' }
AvroResolvedSchema >> incompatibilities [
	"The reasons why no value can be read."

	^ incompatibilities ifNil: [ #(  ) ]
]

{ #category : 'testing' }
AvroResolvedSchema >> isReadable [

	^ incompatibilities isNil
]

{ #category : 'converting' }
AvroResolvedSchema >> jsonWith: aPrinter [
	"I print as the schema of the reader."

	^ readerSchema jsonWith: aPrinter
]

{ #category : 'reading' }
AvroResolvedSchema >> minimumSize [

	^ writerSchema minimumSize
]

{ #category : 'private' }
AvroResolvedSchema >> onlyReadsValues [

	^ AvroError signal: 'a schema that reads the data of another one cannot write, and it does not read the JSON form'
]

{ #category : 'writing' }
AvroResolvedSchema >> plainRankOf: aValue in: anEncoder [

	^ self onlyReadsValues
]

{ #category : 'reading' }
AvroResolvedSchema >> readJsonFrom: aDecoder [

	^ self onlyReadsValues
]

{ #category : 'accessing' }
AvroResolvedSchema >> readerSchema [

	^ readerSchema
]

{ #category : 'initialization' }
AvroResolvedSchema >> setWriter: aWriterSchema reader: aReaderSchema [

	writerSchema := aWriterSchema.
	readerSchema := aReaderSchema
]

{ #category : 'reading' }
AvroResolvedSchema >> skipIn: aDecoder [

	writerSchema skipIn: aDecoder
]

{ #category : 'accessing' }
AvroResolvedSchema >> typeName [

	^ readerSchema typeName
]

{ #category : 'writing' }
AvroResolvedSchema >> writePlain: aValue on: anEncoder [

	^ self onlyReadsValues
]

{ #category : 'accessing' }
AvroResolvedSchema >> writerSchema [

	^ writerSchema
]
