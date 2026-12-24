"
I print a schema in its Parsing Canonical Form. I keep only what changes how bytes are read, I write each name in full, and I give the attributes in the order of the specification.

```
(AvroSchema fromString: '{""size"":4,""name"":""Id"",""namespace"":""org"",""type"":""fixed"",""doc"":""Four bytes""}') canonicalForm
```
"
Class {
	#name : 'AvroCanonicalPrinter',
	#superclass : 'AvroSchemaPrinter',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'private' }
AvroCanonicalPrinter >> define: aSchema with: aBlock [

	| json |
	(names includes: aSchema fullName) ifTrue: [ ^ aSchema fullName ].
	names add: aSchema fullName.
	json := OrderedDictionary new.
	json at: 'name' put: aSchema fullName.
	aBlock value: json.
	^ json
]

{ #category : 'visiting' }
AvroCanonicalPrinter >> jsonOfArray: aSchema [

	^ (self typeOf: aSchema)
		  at: 'items' put: (self jsonOf: aSchema items);
		  yourself
]

{ #category : 'visiting' }
AvroCanonicalPrinter >> jsonOfEnum: aSchema [

	^ self define: aSchema with: [ :json |
			  json at: 'type' put: aSchema typeName.
			  json at: 'symbols' put: aSchema symbols ]
]

{ #category : 'private' }
AvroCanonicalPrinter >> jsonOfField: aField [

	^ OrderedDictionary new
		  at: 'name' put: aField name;
		  at: 'type' put: (self jsonOf: aField type);
		  yourself
]

{ #category : 'visiting' }
AvroCanonicalPrinter >> jsonOfFixed: aSchema [

	^ self define: aSchema with: [ :json |
			  json at: 'type' put: aSchema typeName.
			  json at: 'size' put: aSchema size ]
]

{ #category : 'visiting' }
AvroCanonicalPrinter >> jsonOfMap: aSchema [

	^ (self typeOf: aSchema)
		  at: 'values' put: (self jsonOf: aSchema values);
		  yourself
]

{ #category : 'visiting' }
AvroCanonicalPrinter >> jsonOfPrimitive: aSchema [

	^ aSchema typeName
]

{ #category : 'visiting' }
AvroCanonicalPrinter >> jsonOfRecord: aSchema [
	"An error is a record: the bytes are the same."

	^ self define: aSchema with: [ :json |
			  json at: 'type' put: 'record'.
			  json at: 'fields' put: (aSchema fields collect: [ :each | self jsonOfField: each ]) ]
]
