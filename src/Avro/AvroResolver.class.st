"
I compare the schema of a reader with the schema that data was written with. I answer a schema that takes the bytes of the writer and answers the values of the reader, and I collect each reason why that cannot work.

I follow the rules of the specification:

- Names of types are compared without their namespace, and a type of the reader may have the name of the writer as an alias.
- Fields are found by their name first, and then by their aliases.
- For a union of the reader I take the first type that matches. A record, enum or fixed with the same full name comes before one with only the same short name.
- A type of a union of the writer, or a symbol of an enum, that the reader does not have is an error only when it is in the data. It is an incompatibility all the same.

```
AvroResolver new
	resolve: (AvroSchema fromString: '""int""') for: (AvroSchema fromString: '""double""')
```
"
Class {
	#name : 'AvroResolver',
	#superclass : 'Object',
	#instVars : [
		'path',
		'incompatibilities',
		'records'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'private - incompatibilities' }
AvroResolver >> addKind: aSymbol place: aString reason: aReason [

	^ incompatibilities add: (AvroIncompatibility kind: aSymbol place: aString reason: aReason)
]

{ #category : 'private - records' }
AvroResolver >> addMissingField: aField of: aWriterSchema [

	^ self
		  addKind: #missingDefault
		  place: self place , (path isEmpty
				   ifTrue: [ aField name ]
				   ifFalse: [ '.' , aField name ])
		  reason: ('the writer has no such field in {1}, and the reader has no default for it' format: { aWriterSchema fullName })
]

{ #category : 'private' }
AvroResolver >> at: aString resolve: aWriterSchema for: aReaderSchema [

	| result |
	path addLast: aString.
	result := self resolve: aWriterSchema for: aReaderSchema.
	path removeLast.
	^ result
]

{ #category : 'private - unions' }
AvroResolver >> branchOf: aUnionSchema for: aWriterSchema [
	"Answer the type of the union of the reader that takes the values of the writer, or nil. It is the first one that matches, as the specification says. Two named types can have the same name in two namespaces, and then the one with the same full name is meant."

	aWriterSchema isNamed ifTrue: [
			aUnionSchema branches do: [ :each |
				(each isNamed and: [ each fullName = aWriterSchema fullName and: [ each matches: aWriterSchema ] ]) ifTrue: [ ^ each ] ] ].
	^ aUnionSchema branches detect: [ :each | each matches: aWriterSchema ] ifNone: [ nil ]
]

{ #category : 'private - incompatibilities' }
AvroResolver >> fail: aWriterSchema for: aReaderSchema kind: aSymbol reason: aString [

	^ self unreadable: aWriterSchema for: aReaderSchema because: { (self addKind: aSymbol place: self place reason: aString) }
]

{ #category : 'private - incompatibilities' }
AvroResolver >> failName: aWriterSchema for: aReaderSchema [

	^ self
		  fail: aWriterSchema
		  for: aReaderSchema
		  kind: #name
		  reason: ('the {1} is called {2} by the writer, and {3} by the reader, which has no such alias' format: {
					   aReaderSchema typeName.
					   aWriterSchema fullName.
					   aReaderSchema fullName })
]

{ #category : 'private - incompatibilities' }
AvroResolver >> failType: aWriterSchema for: aReaderSchema [

	(aReaderSchema logicalConflictWith: aWriterSchema) ifNotNil: [ :conflict |
			^ self
				  fail: aWriterSchema
				  for: aReaderSchema
				  kind: #decimal
				  reason: conflict ].
	^ self
		  fail: aWriterSchema
		  for: aReaderSchema
		  kind: #type
		  reason: ('the writer has {1}, and the reader has {2}' format: {
					   aWriterSchema branchName.
					   aReaderSchema branchName })
]

{ #category : 'private - records' }
AvroResolver >> fieldsOf: aWriterSchema for: aReaderSchema [
	"Answer the field of the writer, or nil, for each field of the reader. An alias finds a field only when no other field of the reader has its name."

	| result |
	result := aReaderSchema fields collect: [ :each | aWriterSchema fieldNamed: each name ].
	aReaderSchema fields withIndexDo: [ :each :index |
			(result at: index) ifNil: [
					each aliases do: [ :alias |
							(aWriterSchema fieldNamed: alias) ifNotNil: [ :field |
								((result at: index) isNil and: [ (result includes: field) not ]) ifTrue: [ result at: index put: field ] ] ] ] ].
	^ result
]

{ #category : 'accessing' }
AvroResolver >> incompatibilities [
	"All that I found, in the order of the reader's schema."

	^ incompatibilities asArray
]

{ #category : 'initialization' }
AvroResolver >> initialize [

	super initialize.
	path := OrderedCollection new.
	incompatibilities := OrderedCollection new.
	records := IdentityDictionary new
]

{ #category : 'private - unions' }
AvroResolver >> keeps: anArray in: aUnionSchema [
	"Say whether each branch is read as the branch at the same position in the reader. The union of the reader can then read the data itself."

	^ anArray size = aUnionSchema branches size and: [
			  (1 to: anArray size) allSatisfy: [ :index |
				  (anArray at: index) isReadable and: [ (anArray at: index) type == (aUnionSchema branches at: index) ] ] ]
]

{ #category : 'private' }
AvroResolver >> logicalTypeOf: aWriterSchema for: aReaderSchema [
	"The reader says whether the value has a logical type, and which one. When the writer has the same one with another unit, the numbers have the unit of the writer."

	^ aReaderSchema logicalType ifNotNil: [ :type | type logicalTypeForDataOf: aWriterSchema logicalType ]
]

{ #category : 'accessing' }
AvroResolver >> place [

	| text |
	text := '' join: path.
	^ (text beginsWith: '.')
		  ifTrue: [ text allButFirst ]
		  ifFalse: [ text ]
]

{ #category : 'resolving' }
AvroResolver >> resolve: aWriterSchema for: aReaderSchema [
	"Answer a schema that reads the bytes of the first one as values of the second one. It is not readable when no value of the first one can become a value of the second one."

	aWriterSchema isUnion ifTrue: [ ^ self resolveUnion: aWriterSchema for: aReaderSchema ].
	aReaderSchema isUnion ifTrue: [ ^ self resolve: aWriterSchema forUnion: aReaderSchema ].
	^ aReaderSchema resolve: aWriterSchema with: self
]

{ #category : 'private - unions' }
AvroResolver >> resolve: aWriterSchema forUnion: aReaderSchema [

	| branch type |
	branch := self branchOf: aReaderSchema for: aWriterSchema.
	branch ifNil: [
			^ self
				  fail: aWriterSchema
				  for: aReaderSchema
				  kind: #unionBranch
				  reason: ('the writer has {1}, and no type in the union of the reader matches it: {2}' format: {
							   aWriterSchema branchName.
							   aReaderSchema branchNames }) ].
	type := self resolve: aWriterSchema for: branch.
	type isReadable ifFalse: [ ^ type ].
	^ AvroResolvedBranch new
		  setWriter: aWriterSchema reader: branch;
		  type: type;
		  yourself
]

{ #category : 'resolving' }
AvroResolver >> resolveArray: aWriterSchema for: aReaderSchema [
	"The specification compares only the types of the items here, not the fields and branches in them. When those have no value that can be read, an empty array still can be read."

	| items |
	aWriterSchema class = aReaderSchema class ifFalse: [ ^ self failType: aWriterSchema for: aReaderSchema ].
	items := self at: '[]' resolve: aWriterSchema items for: aReaderSchema items.
	(aReaderSchema matches: aWriterSchema) ifFalse: [
		^ self unreadable: aWriterSchema for: aReaderSchema because: items incompatibilities ].
	^ items == aReaderSchema items
		  ifTrue: [ aReaderSchema ]
		  ifFalse: [ aReaderSchema class new items: items ]
]

{ #category : 'resolving' }
AvroResolver >> resolveEnum: aWriterSchema for: aReaderSchema [

	| symbols missing |
	aWriterSchema class = aReaderSchema class ifFalse: [ ^ self failType: aWriterSchema for: aReaderSchema ].
	(aReaderSchema matchesNameOf: aWriterSchema) ifFalse: [ ^ self failName: aWriterSchema for: aReaderSchema ].
	aWriterSchema symbols = aReaderSchema symbols ifTrue: [ ^ aReaderSchema ].
	missing := aWriterSchema symbols reject: [ :each | (aReaderSchema indexOfSymbol: each) > 0 ].
	(missing isNotEmpty and: [ aReaderSchema default isNil ]) ifTrue: [
			| node |
			node := self
				        fail: aWriterSchema
				        for: aReaderSchema
				        kind: #enumSymbols
				        reason: ('the enum {1} of the reader has no default, and not these symbols: {2}' format: {
							         aReaderSchema fullName.
							         (', ' join: missing) }).
			missing size = aWriterSchema symbols size ifTrue: [ ^ node ] ].
	symbols := aWriterSchema symbols collect: [ :each |
			           (missing includes: each)
				           ifTrue: [ aReaderSchema default ]
				           ifFalse: [ each ] ].
	^ AvroResolvedEnum new
		  setWriter: aWriterSchema reader: aReaderSchema;
		  symbols: symbols;
		  yourself
]

{ #category : 'private - records' }
AvroResolver >> resolveFieldsOf: aResolvedRecord [

	| writer reader matched |
	writer := aResolvedRecord writerSchema.
	reader := aResolvedRecord readerSchema.
	matched := self fieldsOf: writer for: reader.
	reader fields with: matched do: [ :field :writerField |
			writerField
				ifNil: [
						field hasDefault
							ifTrue: [ aResolvedRecord addDefaultOf: field ]
							ifFalse: [ aResolvedRecord addIncompatibilities: { (self addMissingField: field of: writer) } ] ]
				ifNotNil: [
						| type |
						type := self at: '.' , field name resolve: writerField type for: field type.
						type isReadable
							ifTrue: [ aResolvedRecord read: writerField with: type into: field ]
							ifFalse: [ aResolvedRecord addIncompatibilities: type incompatibilities ] ] ]
]

{ #category : 'resolving' }
AvroResolver >> resolveFixed: aWriterSchema for: aReaderSchema [

	| conflict |
	aWriterSchema class = aReaderSchema class ifFalse: [ ^ self failType: aWriterSchema for: aReaderSchema ].
	(aReaderSchema matchesNameOf: aWriterSchema) ifFalse: [ ^ self failName: aWriterSchema for: aReaderSchema ].
	aWriterSchema size = aReaderSchema size ifFalse: [
			^ self
				  fail: aWriterSchema
				  for: aReaderSchema
				  kind: #fixedSize
				  reason: ('{1} has {2} bytes for the writer, and {3} for the reader' format: {
							   aReaderSchema fullName.
							   aWriterSchema size.
							   aReaderSchema size }) ].
	conflict := aReaderSchema logicalConflictWith: aWriterSchema.
	conflict ifNotNil: [
			^ self
				  fail: aWriterSchema
				  for: aReaderSchema
				  kind: #decimal
				  reason: conflict ].
	^ aReaderSchema withLogicalType: (self logicalTypeOf: aWriterSchema for: aReaderSchema)
]

{ #category : 'resolving' }
AvroResolver >> resolveMap: aWriterSchema for: aReaderSchema [
	"As for an array, an empty map can be read when the types of the values match."

	| values |
	aWriterSchema class = aReaderSchema class ifFalse: [ ^ self failType: aWriterSchema for: aReaderSchema ].
	values := self at: '{}' resolve: aWriterSchema values for: aReaderSchema values.
	(aReaderSchema matches: aWriterSchema) ifFalse: [
		^ self unreadable: aWriterSchema for: aReaderSchema because: values incompatibilities ].
	^ values == aReaderSchema values
		  ifTrue: [ aReaderSchema ]
		  ifFalse: [ aReaderSchema class new values: values ]
]

{ #category : 'resolving' }
AvroResolver >> resolvePrimitive: aWriterSchema for: aReaderSchema [

	(aReaderSchema matches: aWriterSchema) ifFalse: [ ^ self failType: aWriterSchema for: aReaderSchema ].
	^ (aWriterSchema schemaToReadAs: aReaderSchema) withLogicalType: (self logicalTypeOf: aWriterSchema for: aReaderSchema)
]

{ #category : 'resolving' }
AvroResolver >> resolveRecord: aWriterSchema for: aReaderSchema [
	"A record can contain itself. The second time I answer what I am still working on."

	| node known |
	aWriterSchema class = aReaderSchema class ifFalse: [ ^ self failType: aWriterSchema for: aReaderSchema ].
	(aReaderSchema matchesNameOf: aWriterSchema) ifFalse: [ ^ self failName: aWriterSchema for: aReaderSchema ].
	known := records at: aWriterSchema ifAbsentPut: [ IdentityDictionary new ].
	^ known at: aReaderSchema ifAbsent: [
			  node := AvroResolvedRecord new.
			  node setWriter: aWriterSchema reader: aReaderSchema.
			  known at: aReaderSchema put: node.
			  self resolveFieldsOf: node.
			  node ]
]

{ #category : 'private - unions' }
AvroResolver >> resolveUnion: aWriterSchema for: aReaderSchema [
	"Each type of the writer has its own way to the reader. One that has none is an error only when the data has a value of it."

	| types |
	types := aWriterSchema branches collect: [ :each | self resolve: each for: aReaderSchema ].
	(types noneSatisfy: [ :each | each isReadable ]) ifTrue: [
		^ self unreadable: aWriterSchema for: aReaderSchema because: (types flatCollect: [ :each | each incompatibilities ]) ].
	(aReaderSchema isUnion and: [ self keeps: types in: aReaderSchema ]) ifTrue: [ ^ aReaderSchema ].
	^ AvroResolvedUnion new
		  setWriter: aWriterSchema reader: aReaderSchema;
		  branches: types;
		  yourself
]

{ #category : 'private - incompatibilities' }
AvroResolver >> unreadable: aWriterSchema for: aReaderSchema because: aCollection [

	^ AvroUnreadableSchema new
		  setWriter: aWriterSchema reader: aReaderSchema;
		  addIncompatibilities: aCollection;
		  yourself
]
