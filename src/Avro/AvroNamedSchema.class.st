"
I am the root of the types that a schema defines once with a name and then refers to: records, enums and fixed.

My fullName is the namespace and the name. My aliases are full names too: a reader uses them to accept data that was written with an older name.

```
(AvroSchema fromString: '{""type"":""fixed"",""name"":""org.example.Hash"",""aliases"":[""Digest""],""size"":16}') aliases
```
"
Class {
	#name : 'AvroNamedSchema',
	#superclass : 'AvroSchema',
	#instVars : [
		'name',
		'namespace',
		'aliases',
		'doc',
		'fullName'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroNamedSchema >> aliases [
	"The other full names that data of my type may have been written with."

	^ aliases
]

{ #category : 'accessing' }
AvroNamedSchema >> aliases: anArray [

	aliases := anArray
]

{ #category : 'accessing' }
AvroNamedSchema >> branchName [

	^ self fullName
]

{ #category : 'accessing' }
AvroNamedSchema >> doc [

	^ doc
]

{ #category : 'accessing' }
AvroNamedSchema >> doc: aString [

	doc := aString
]

{ #category : 'accessing' }
AvroNamedSchema >> fullName [

	^ fullName
]

{ #category : 'initialization' }
AvroNamedSchema >> initialize [

	super initialize.
	aliases := #(  )
]

{ #category : 'testing' }
AvroNamedSchema >> isNamed [
	^ true
]

{ #category : 'resolving' }
AvroNamedSchema >> matches: aWriterSchema [

	^ (super matches: aWriterSchema) and: [ self matchesNameOf: aWriterSchema ]
]

{ #category : 'resolving' }
AvroNamedSchema >> matchesNameOf: aWriterSchema [
	"The specification compares names without their namespace. I do the same with my aliases."

	^ name = aWriterSchema name or: [
		  aliases anySatisfy: [ :each | (each copyAfterLast: $.) = aWriterSchema name or: [ each = aWriterSchema name ] ] ]
]

{ #category : 'accessing' }
AvroNamedSchema >> name [
	"My name without the namespace."

	^ name
]

{ #category : 'accessing' }
AvroNamedSchema >> name: aString namespace: aNamespace [

	name := aString.
	namespace := aNamespace.
	fullName := namespace isEmpty
		            ifTrue: [ name ]
		            ifFalse: [ namespace , '.' , name ]
]

{ #category : 'accessing' }
AvroNamedSchema >> namespace [
	"My namespace, which is an empty string when I have none."

	^ namespace
]
