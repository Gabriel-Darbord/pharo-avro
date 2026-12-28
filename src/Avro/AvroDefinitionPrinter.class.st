"
I print a type so that two definitions of it can be compared. They are the same when all is equal but the documentation and the aliases. Confluent's registry has the same rule.

I print the other types in it only by their names, and the keys have no order.

```
| schemas |
schemas := #( '{""type"":""fixed"",""name"":""Id"",""size"":4}' '{""type"":""fixed"",""name"":""Id"",""size"":4,""doc"":""Four bytes""}' ) collect: [ :each |
	AvroSchema fromString: each ].
(AvroDefinitionPrinter new definitionOf: schemas first) = (AvroDefinitionPrinter new definitionOf: schemas last)
```
"
Class {
	#name : 'AvroDefinitionPrinter',
	#superclass : 'AvroSchemaPrinter',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'private' }
AvroDefinitionPrinter >> define: aSchema with: aBlock [

	names ifNotEmpty: [ ^ aSchema fullName ].
	^ self undocumented: (super define: aSchema with: aBlock)
]

{ #category : 'printing' }
AvroDefinitionPrinter >> definitionOf: aSchema [

	^ self withoutOrder: (self jsonOf: aSchema)
]

{ #category : 'private' }
AvroDefinitionPrinter >> jsonOfField: aField [

	^ self undocumented: (super jsonOfField: aField)
]

{ #category : 'private' }
AvroDefinitionPrinter >> undocumented: aDictionary [

	#( 'doc' 'aliases' ) do: [ :each | aDictionary removeKey: each ifAbsent: [ ] ].
	^ aDictionary
]

{ #category : 'private' }
AvroDefinitionPrinter >> withoutOrder: aJsonValue [
	"Two ordered dictionaries are only equal when their keys have the same order."

	aJsonValue isArray ifTrue: [ ^ aJsonValue collect: [ :each | self withoutOrder: each ] ].
	aJsonValue isDictionary ifFalse: [ ^ aJsonValue ].
	^ (aJsonValue associations collect: [ :each | each key -> (self withoutOrder: each value) ]) asDictionary
]
