"
I turn a schema into the JSON values of its text. I print a type with a name in full the first time, and then only its name.

```
AvroSchemaPrinter new jsonOf: (AvroSchema fromString: '{""type"":""map"",""values"":""int""}')
```
"
Class {
	#name : 'AvroSchemaPrinter',
	#superclass : 'Object',
	#instVars : [
		'names',
		'namespace'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'private' }
AvroSchemaPrinter >> aliasFor: aFullName in: aNamespace [
	"A reader completes an alias that has no dot with the namespace of its type."

	| dot |
	aNamespace isEmpty ifTrue: [ ^ aFullName ].
	dot := aFullName lastIndexOf: $..
	dot = 0 ifTrue: [ ^ '.' , aFullName ].
	^ (aFullName first: dot - 1) = aNamespace
		  ifTrue: [ aFullName allButFirst: dot ]
		  ifFalse: [ aFullName ]
]

{ #category : 'private' }
AvroSchemaPrinter >> define: aSchema with: aBlock [
	"Answer the name of the type if I printed it before."

	| json |
	(names includes: aSchema fullName) ifTrue: [ ^ self referenceTo: aSchema ].
	names add: aSchema fullName.
	json := self typeOf: aSchema.
	json at: 'name' put: aSchema name.
	aSchema namespace = namespace ifFalse: [ json at: 'namespace' put: aSchema namespace ].
	aSchema doc ifNotNil: [ :doc | json at: 'doc' put: doc ].
	aSchema aliases ifNotEmpty: [ :aliases |
		json at: 'aliases' put: (aliases collect: [ :each | self aliasFor: each in: aSchema namespace ]) ].
	aBlock value: json.
	^ json
		  addAll: aSchema attributes;
		  yourself
]

{ #category : 'initialization' }
AvroSchemaPrinter >> initialize [

	super initialize.
	names := Set new.
	namespace := ''
]

{ #category : 'printing' }
AvroSchemaPrinter >> jsonOf: aSchema [

	^ aSchema jsonWith: self
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfArray: aSchema [

	^ (self typeOf: aSchema)
		  at: 'items' put: (self jsonOf: aSchema items);
		  addAll: aSchema attributes;
		  yourself
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfEnum: aSchema [

	^ self define: aSchema with: [ :json |
			  json at: 'symbols' put: aSchema symbols.
			  aSchema default ifNotNil: [ :default | json at: 'default' put: default ] ]
]

{ #category : 'private' }
AvroSchemaPrinter >> jsonOfField: aField [

	| json |
	json := OrderedDictionary new.
	json at: 'name' put: aField name.
	aField doc ifNotNil: [ :doc | json at: 'doc' put: doc ].
	json at: 'type' put: (self jsonOf: aField type).
	aField hasDefault ifTrue: [ json at: 'default' put: aField default ].
	aField order = 'ascending' ifFalse: [ json at: 'order' put: aField order ].
	aField aliases ifNotEmpty: [ :aliases | json at: 'aliases' put: aliases ].
	^ json
		  addAll: aField attributes;
		  yourself
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfFixed: aSchema [

	^ self define: aSchema with: [ :json | json at: 'size' put: aSchema size ]
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfMap: aSchema [

	^ (self typeOf: aSchema)
		  at: 'values' put: (self jsonOf: aSchema values);
		  addAll: aSchema attributes;
		  yourself
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfPrimitive: aSchema [

	| attributes |
	attributes := aSchema attributes.
	^ attributes ifEmpty: [ aSchema typeName ] ifNotEmpty: [
			  (self typeOf: aSchema)
				  addAll: attributes;
				  yourself ]
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfRecord: aSchema [

	^ self define: aSchema with: [ :json |
			  | outer |
			  outer := namespace.
			  namespace := aSchema namespace.
			  json at: 'fields' put: (aSchema fields collect: [ :each | self jsonOfField: each ]).
			  namespace := outer ]
]

{ #category : 'visiting' }
AvroSchemaPrinter >> jsonOfUnion: aSchema [

	^ aSchema branches collect: [ :each | self jsonOf: each ]
]

{ #category : 'accessing' }
AvroSchemaPrinter >> knowTypesOf: aSchema [
	"Print the types that are in this schema only by their names, as if I had printed it before."

	aSchema allSchemasDo: [ :each | each isNamed ifTrue: [ names add: each fullName ] ]
]

{ #category : 'private' }
AvroSchemaPrinter >> referenceTo: aSchema [
	"A name without a namespace is looked up in the namespace around it first, so it needs a dot when another type there has the same name."

	^ (aSchema namespace isEmpty and: [ names includes: namespace , '.' , aSchema name ])
		  ifTrue: [ '.' , aSchema name ]
		  ifFalse: [ aSchema fullName ]
]

{ #category : 'private' }
AvroSchemaPrinter >> typeOf: aSchema [

	^ OrderedDictionary new
		  at: 'type' put: aSchema typeName;
		  yourself
]
