"
I make schemas from their JSON text, and check them against the rules of the specification. An error gives the path to the wrong part.

I remember the types that I read, so that a schema can use the types of another file:

```
| parser |
parser := AvroSchemaParser new.
parser parseString: '{""type"":""enum"",""name"":""Suit"",""symbols"":[""HEARTS"",""SPADES""]}'.
parser parseString: '{""type"":""array"",""items"":""Suit""}'
```

A file that another program wrote may have a schema with invalid names or defaults. The data can be read all the same, so beLenient makes me accept them.

A schema registry may write a type out again in a schema that uses it from another text. Send me acceptSameDefinitions for such texts.
"
Class {
	#name : 'AvroSchemaParser',
	#superclass : 'Object',
	#instVars : [
		'names',
		'aliases',
		'path',
		'pendingFields',
		'isLenient',
		'ignoresLogicalTypes',
		'earlierNames',
		'acceptsSameDefinitions'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'configuring' }
AvroSchemaParser >> acceptSameDefinitions [
	"Accept a text that defines a type of an earlier text again, when both definitions are the same. The schema then has the earlier type."

	acceptsSameDefinitions := true
]

{ #category : 'parsing - names' }
AvroSchemaParser >> aliasesOf: aDictionary [

	| json |
	json := (aDictionary at: 'aliases' ifAbsent: [ nil ]) ifNil: [ ^ #(  ) ].
	(json isArray and: [ json allSatisfy: [ :each | each isString ] ]) ifFalse: [
			^ isLenient
				  ifTrue: [ #(  ) ]
				  ifFalse: [ self at: 'aliases' do: [ self fail: 'the aliases are an array of strings' ] ] ].
	^ json asOrderedCollection removeDuplicates asArray
]

{ #category : 'parsing - types' }
AvroSchemaParser >> arrayFrom: aDictionary in: aNamespace [

	| items |
	items := self require: 'items' in: aDictionary.
	items := self at: 'items' do: [ self schemaFrom: items in: aNamespace ].
	^ self
		  finish: (AvroArraySchema new
				   items: items;
				   yourself)
		  from: aDictionary
		  without: #( 'type' 'items' )
]

{ #category : 'error handling' }
AvroSchemaParser >> at: aKey do: aBlock [
	"Evaluate the block for the part of the JSON text under the key."

	| result |
	path addLast: aKey.
	result := aBlock value.
	path removeLast.
	^ result
]

{ #category : 'reading' }
AvroSchemaParser >> attributesOf: aDictionary without: keys [

	| result |
	result := OrderedDictionary new.
	aDictionary keysAndValuesDo: [ :key :value | (keys includes: key) ifFalse: [ result at: key put: value ] ].
	aDictionary
		at: 'doc'
		ifPresent: [ :doc | (doc isString or: [ (keys includes: 'doc') not ]) ifFalse: [ result at: 'doc' put: doc ] ].
	^ result
]

{ #category : 'configuring' }
AvroSchemaParser >> beLenient [
	"Accept invalid names and defaults. A wrong default is then an error only when a reader needs it."

	isLenient := true
]

{ #category : 'testing' }
AvroSchemaParser >> canDefineAgain: aFullName [

	^ acceptsSameDefinitions and: [ earlierNames includesKey: aFullName ]
]

{ #category : 'checking' }
AvroSchemaParser >> checkAliases [

	aliases keysAndValuesDo: [ :alias :schema |
			| other |
			other := names at: alias ifAbsent: [ schema ].
			other == schema ifFalse: [
					self fail: ('the alias "{1}" of "{2}" is the name of another type' format: {
								 alias.
								 schema fullName }) ] ]
]

{ #category : 'checking' }
AvroSchemaParser >> checkDefaults [
	"A default may be a value of a type that ends after the field, so I check them last. A lenient parser accepts a wrong one, and the field remembers why it cannot be used."

	| encoder |
	encoder := AvroDefaultEncoder new.
	pendingFields do: [ :each |
			[ each key checkDefaultWith: encoder ]
				on: AvroError
				do: [ :error |
						isLenient ifFalse: [
								path := each value.
								self fail: ('the default does not fit the type of the field: {1}' format: { error messageText }) ] ] ]
]

{ #category : 'parsing - fields' }
AvroSchemaParser >> checkFieldNamesOf: aRecordSchema [
	"The names, and the aliases, of the fields of a record are all different."

	| owners |
	owners := Dictionary new.
	aRecordSchema fields withIndexDo: [ :field :index |
			self at: index - 1 do: [
					(owners at: field name ifAbsentPut: [ field ]) == field ifFalse: [
						self fail: ('the record has a field "{1}" already' format: { field name }) ] ] ].
	isLenient ifTrue: [ ^ self ].
	aRecordSchema fields withIndexDo: [ :field :index |
			self at: index - 1 do: [
					field aliases do: [ :alias |
							(owners at: alias ifAbsentPut: [ field ]) == field ifFalse: [
								self fail: ('the alias "{1}" is the name or an alias of another field' format: { alias }) ] ] ] ]
]

{ #category : 'parsing - names' }
AvroSchemaParser >> checkFullName: aString [
	"The parts between the dots are names. A substring that is empty counts too."

	| start |
	start := 1.
	[
		| end |
		end := aString indexOf: $. startingAt: start ifAbsent: [ aString size + 1 ].
		(self isValidName: (aString copyFrom: start to: end - 1)) ifFalse: [ self failName: aString ].
		start := end + 1.
		end <= aString size ] whileTrue
]

{ #category : 'checking' }
AvroSchemaParser >> checkFullNameIsFree: aFullName [

	(isLenient not and: [ (AvroSchema primitiveNamed: aFullName) isNotNil ]) ifTrue: [
		self fail: ('"{1}" is the name of a primitive type' format: { aFullName }) ].
	((names includesKey: aFullName) and: [ (self canDefineAgain: aFullName) not ]) ifTrue: [
		self fail: ('"{1}" is defined already' format: { aFullName }) ]
]

{ #category : 'parsing - types' }
AvroSchemaParser >> checkSymbols: anArray [

	| seen |
	seen := Set new.
	anArray withIndexDo: [ :each :index |
			self at: index - 1 do: [
					each isString ifFalse: [ self fail: 'a symbol is a string' ].
					(isLenient or: [ self isValidName: each ]) ifFalse: [ self failName: each ].
					(seen includes: each) ifTrue: [ self fail: ('the enum has the symbol "{1}" twice' format: { each }) ].
					seen add: each ] ]
]

{ #category : 'parsing - names' }
AvroSchemaParser >> define: aSchema from: aDictionary in: aNamespace [
	"Give the schema its name, and make it known before its fields are read: they may use it. When a text before had the type, its name keeps meaning that one."

	| name namespace dot |
	name := self requireString: 'name' in: aDictionary.
	dot := name lastIndexOf: $..
	namespace := dot = 0
		             ifTrue: [ self namespaceOf: aDictionary in: aNamespace ]
		             ifFalse: [ name first: dot - 1 ].
	self at: 'name' do: [
			isLenient ifFalse: [ self checkFullName: name ].
			aSchema name: (name allButFirst: dot) namespace: namespace.
			self checkFullNameIsFree: aSchema fullName ].
	aSchema doc: (self docOf: aDictionary).
	aSchema aliases: ((self aliasesOf: aDictionary) collect: [ :each | self fullAlias: each in: namespace ]).
	(names at: aSchema fullName ifAbsentPut: [ aSchema ]) == aSchema ifTrue: [
		aSchema aliases do: [ :each | self register: each for: aSchema ] ].
	^ aSchema
]

{ #category : 'reading' }
AvroSchemaParser >> docOf: aDictionary [
	"Answer the documentation, or nil. One that is no string stays with the other attributes."

	^ aDictionary at: 'doc' ifPresent: [ :doc | doc isString ifTrue: [ doc ] ] ifAbsent: [ nil ]
]

{ #category : 'parsing - types' }
AvroSchemaParser >> enumFrom: aDictionary in: aNamespace [

	| schema symbols |
	schema := self define: AvroEnumSchema new from: aDictionary in: aNamespace.
	symbols := self requireArray: 'symbols' in: aDictionary.
	self at: 'symbols' do: [ self checkSymbols: symbols ].
	schema symbols: symbols.
	aDictionary at: 'default' ifPresent: [ :default | self at: 'default' do: [ self setDefault: default of: schema ] ].
	^ self finishNamed: schema from: aDictionary without: #( 'symbols' 'default' )
]

{ #category : 'error handling' }
AvroSchemaParser >> fail: aReason [

	^ AvroSchemaError signal: aReason at: (String streamContents: [ :stream |
				   path do: [ :each |
						   stream
							   nextPut: $/;
							   nextPutAll: each asString ] ])
]

{ #category : 'error handling' }
AvroSchemaParser >> failName: aString [

	^ self fail:
		  ('"{1}" is not a valid name: it has letters, digits and underscores, and does not begin with a digit' format: { aString })
]

{ #category : 'error handling' }
AvroSchemaParser >> failUnknown: aName [

	^ self fail: ('no type has the name "{1}" here' format: { aName })
]

{ #category : 'parsing - fields' }
AvroSchemaParser >> fieldFrom: aDictionary in: aNamespace [

	| field name type |
	aDictionary isDictionary ifFalse: [ self fail: 'a field is an object' ].
	name := self requireString: 'name' in: aDictionary.
	(isLenient or: [ self isValidName: name ]) ifFalse: [ self at: 'name' do: [ self failName: name ] ].
	field := AvroField new
		         name: name;
		         yourself.
	type := self require: 'type' in: aDictionary.
	field type: (self at: 'type' do: [ self schemaFrom: type in: aNamespace ]).
	self setOptionsOf: field from: aDictionary.
	field attributes: (self attributesOf: aDictionary without: #( 'name' 'type' 'doc' 'default' 'order' 'aliases' )).
	^ field
]

{ #category : 'finishing' }
AvroSchemaParser >> finish: aSchema from: aDictionary without: keys [

	aSchema attributes: (self attributesOf: aDictionary without: keys).
	ignoresLogicalTypes ifFalse: [ aSchema logicalType: (AvroLogicalType for: aSchema) ].
	^ aSchema
]

{ #category : 'finishing' }
AvroSchemaParser >> finishNamed: aSchema from: aDictionary without: keys [

	self finish: aSchema from: aDictionary without: #( 'type' 'name' 'namespace' 'doc' 'aliases' ) , keys.
	^ self knownTypeFor: aSchema
]

{ #category : 'parsing - types' }
AvroSchemaParser >> fixedFrom: aDictionary in: aNamespace [

	| schema size |
	schema := self define: AvroFixedSchema new from: aDictionary in: aNamespace.
	size := self require: 'size' in: aDictionary.
	(size isInteger and: [ size >= 0 ]) ifFalse: [ self at: 'size' do: [ self fail: 'the size of a fixed is a number of bytes' ] ].
	schema size: size.
	^ self finishNamed: schema from: aDictionary without: #( 'size' )
]

{ #category : 'parsing - names' }
AvroSchemaParser >> fullAlias: anAlias in: aNamespace [
	"An alias without a dot is in the namespace of its type. A dot in front says that it has none."

	(anAlias beginsWith: '.') ifTrue: [ ^ anAlias allButFirst ].
	^ (aNamespace isEmpty or: [ anAlias includes: $. ])
		  ifTrue: [ anAlias ]
		  ifFalse: [ aNamespace , '.' , anAlias ]
]

{ #category : 'configuring' }
AvroSchemaParser >> ignoreLogicalTypes [

	ignoresLogicalTypes := true
]

{ #category : 'initialization' }
AvroSchemaParser >> initialize [

	super initialize.
	names := Dictionary new.
	aliases := Dictionary new.
	isLenient := false.
	ignoresLogicalTypes := false.
	acceptsSameDefinitions := false
]

{ #category : 'parsing - names' }
AvroSchemaParser >> isValidName: aString [
	"Only the letters, digits and underscore of ASCII, and no digit in front."

	^ aString isNotEmpty and: [
			  (aString first between: $0 and: $9) not and: [
					  aString allSatisfy: [ :char |
						  (char between: $a and: $z) or: [ (char between: $A and: $Z) or: [ (char between: $0 and: $9) or: [ char = $_ ] ] ] ] ] ]
]

{ #category : 'finishing' }
AvroSchemaParser >> knownTypeFor: aSchema [
	"Answer the schema itself, or the type of an earlier text that it defines again. The types in it are the known ones already, so only their names are compared."

	| known |
	known := names at: aSchema fullName.
	(known == aSchema or: [ (AvroDefinitionPrinter new definitionOf: known) = (AvroDefinitionPrinter new definitionOf: aSchema) ])
		ifTrue: [ ^ known ].
	^ self at: 'name' do: [ self fail: ('"{1}" is defined already, and this definition differs' format: { aSchema fullName }) ]
]

{ #category : 'parsing - types' }
AvroSchemaParser >> mapFrom: aDictionary in: aNamespace [

	| values |
	values := self require: 'values' in: aDictionary.
	values := self at: 'values' do: [ self schemaFrom: values in: aNamespace ].
	^ self
		  finish: (AvroMapSchema new
				   values: values;
				   yourself)
		  from: aDictionary
		  without: #( 'type' 'values' )
]

{ #category : 'parsing - names' }
AvroSchemaParser >> namespaceOf: aDictionary in: aNamespace [

	| namespace |
	namespace := (aDictionary at: 'namespace' ifAbsent: [ nil ]) ifNil: [ ^ aNamespace ].
	self at: 'namespace' do: [
			namespace isString ifFalse: [ self fail: 'a namespace is a string' ].
			(isLenient or: [ namespace isEmpty ]) ifFalse: [ self checkFullName: namespace ] ].
	^ namespace
]

{ #category : 'parsing' }
AvroSchemaParser >> parse: aJsonValue [
	"Answer the schema for JSON values. The types that it defines are known to the next schema, unless there was an error."

	| knownAliases schema |
	earlierNames := names copy.
	knownAliases := aliases copy.
	path := OrderedCollection new.
	pendingFields := OrderedCollection new.
	schema := [ self schemaFrom: aJsonValue in: '' ] ifCurtailed: [
			          names := earlierNames.
			          aliases := knownAliases ].
	[
		self checkAliases.
		self checkDefaults ] ifCurtailed: [
			names := earlierNames.
			aliases := knownAliases ].
	^ schema
]

{ #category : 'parsing' }
AvroSchemaParser >> parseString: aString [

	^ self parse: (AvroJsonReader parse: aString)
]

{ #category : 'parsing - types' }
AvroSchemaParser >> recordFrom: aDictionary in: aNamespace [

	| schema fields |
	schema := self define: AvroRecordSchema new from: aDictionary in: aNamespace.
	schema isError: (aDictionary at: 'type') = 'error'.
	fields := self requireArray: 'fields' in: aDictionary.
	self at: 'fields' do: [
			schema fields:
				(fields collectWithIndex: [ :each :index | self at: index - 1 do: [ self fieldFrom: each in: schema namespace ] ]).
			self checkFieldNamesOf: schema ].
	^ self finishNamed: schema from: aDictionary without: #( 'fields' )
]

{ #category : 'parsing - names' }
AvroSchemaParser >> register: anAlias for: aSchema [

	isLenient ifTrue: [ ^ self ].
	(aliases at: anAlias ifAbsentPut: [ aSchema ]) == aSchema ifFalse: [
		self at: 'aliases' do: [ self fail: ('another type has the alias "{1}"' format: { anAlias }) ] ]
]

{ #category : 'reading' }
AvroSchemaParser >> require: aKey in: aDictionary [

	^ aDictionary at: aKey ifAbsent: [ self fail: ('"{1}" is missing' format: { aKey }) ]
]

{ #category : 'reading' }
AvroSchemaParser >> requireArray: aKey in: aDictionary [

	| value |
	value := self require: aKey in: aDictionary.
	value isArray ifFalse: [ self at: aKey do: [ self fail: ('the {1} are an array' format: { aKey }) ] ].
	^ value
]

{ #category : 'reading' }
AvroSchemaParser >> requireString: aKey in: aDictionary [

	| value |
	value := self require: aKey in: aDictionary.
	value isString ifFalse: [ self at: aKey do: [ self fail: ('the {1} is a string' format: { aKey }) ] ].
	^ value
]

{ #category : 'parsing - types' }
AvroSchemaParser >> schemaFrom: aJsonValue in: aNamespace [

	aJsonValue isString ifTrue: [ ^ self typeNamed: aJsonValue in: aNamespace ].
	aJsonValue isArray ifTrue: [ ^ self unionFrom: aJsonValue in: aNamespace ].
	aJsonValue isDictionary ifTrue: [ ^ self typeFrom: aJsonValue in: aNamespace ].
	^ self fail: ('a schema is a string, an array or an object, not {1}' format: { (AvroJsonWriter print: aJsonValue) })
]

{ #category : 'parsing - types' }
AvroSchemaParser >> setDefault: aJsonValue of: anEnumSchema [

	(aJsonValue isString and: [ (anEnumSchema indexOfSymbol: aJsonValue) > 0 ]) ifTrue: [ ^ anEnumSchema default: aJsonValue ].
	isLenient ifFalse: [ self fail: ('the default {1} is not a symbol of the enum' format: { (AvroJsonWriter print: aJsonValue) }) ]
]

{ #category : 'parsing - fields' }
AvroSchemaParser >> setOptionsOf: aField from: aDictionary [

	aField doc: (self docOf: aDictionary).
	aField aliases: (self aliasesOf: aDictionary).
	aDictionary at: 'order' ifPresent: [ :order |
			(#( 'ascending' 'descending' 'ignore' ) includes: order)
				ifTrue: [ aField order: order ]
				ifFalse: [ isLenient ifFalse: [ self at: 'order' do: [ self fail: 'the order is "ascending", "descending" or "ignore"' ] ] ] ].
	aDictionary at: 'default' ifPresent: [ :default |
			aField default: default.
			pendingFields add: aField -> (path copyWith: 'default') ]
]

{ #category : 'parsing - types' }
AvroSchemaParser >> typeFrom: aDictionary in: aNamespace [

	| type |
	type := self require: 'type' in: aDictionary.
	type isString ifFalse: [
			isLenient ifFalse: [
					^ self
						  at: 'type'
						  do: [ self fail: 'the type of an object is a string; an array or an object can only stand where the whole schema stands' ] ].
			^ self at: 'type' do: [ self schemaFrom: type in: aNamespace ] ].
	(AvroSchema primitiveNamed: type) ifNotNil: [ :class | ^ self finish: class new from: aDictionary without: #( 'type' ) ].
	(type = 'record' or: [ type = 'error' ]) ifTrue: [ ^ self recordFrom: aDictionary in: aNamespace ].
	type = 'enum' ifTrue: [ ^ self enumFrom: aDictionary in: aNamespace ].
	type = 'fixed' ifTrue: [ ^ self fixedFrom: aDictionary in: aNamespace ].
	type = 'array' ifTrue: [ ^ self arrayFrom: aDictionary in: aNamespace ].
	type = 'map' ifTrue: [ ^ self mapFrom: aDictionary in: aNamespace ].
	^ self at: 'type' do: [ self typeNamed: type in: aNamespace ]
]

{ #category : 'accessing' }
AvroSchemaParser >> typeNamed: aFullName [
	"Answer a type that I read, or nil."

	^ names at: aFullName ifAbsent: [ nil ]
]

{ #category : 'parsing - types' }
AvroSchemaParser >> typeNamed: aName in: aNamespace [
	"A name without a dot is a primitive type, or a type of the namespace around it, or else one that has no namespace."

	(AvroSchema primitiveNamed: aName) ifNotNil: [ :class | ^ class new ].
	(aName beginsWith: '.') ifTrue: [ ^ names at: aName allButFirst ifAbsent: [ self failUnknown: aName ] ].
	((aName includes: $.) or: [ aNamespace isEmpty ]) ifFalse: [ names at: aNamespace , '.' , aName ifPresent: [ :type | ^ type ] ].
	^ names at: aName ifAbsent: [ self failUnknown: aName ]
]

{ #category : 'parsing - types' }
AvroSchemaParser >> unionFrom: anArray in: aNamespace [

	| branches seen |
	seen := Set new.
	branches := anArray collectWithIndex: [ :each :index |
			            self at: index - 1 do: [
					            | branch |
					            branch := self schemaFrom: each in: aNamespace.
					            branch isUnion ifTrue: [ self fail: 'a union cannot contain another union' ].
					            (seen includes: branch branchName) ifTrue: [
						            self fail: ('the union has "{1}" twice' format: { branch branchName }) ].
					            seen add: branch branchName.
					            branch ] ].
	^ AvroUnionSchema new
		  branches: branches;
		  yourself
]
