"
I make a class for each record of a schema that has none yet: with a variable and two accessors for each field. AvroMapper sends me with makeClassesIn:prefix:.

I never replace a class that is there. A field whose name would be an important message of all objects, such as class or hash, or a word of the language, such as self, gets the end ""Value"": classValue.

```
| schema mapper |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""Point"",""fields"":[{""name"":""x"",""type"":""int""},{""name"":""y"",""type"":""int""}]}'.
mapper := AvroMapper on: schema.
mapper makeClassesIn: 'Example-Records' prefix: 'Example'.
mapper decode: #[ 2 4 ]
```
"
Class {
	#name : 'AvroClassMaker',
	#superclass : 'Object',
	#instVars : [
		'mapper',
		'packageName',
		'prefix'
	],
	#category : 'Avro-Objects',
	#package : 'Avro',
	#tag : 'Objects'
}

{ #category : 'naming' }
AvroClassMaker class >> accessorFor: aFieldName [
	"Answer the name of the variable and of the accessors for a field."

	| names |
	names := self accessorsFor: aFieldName.
	^ (self isTaken: names first)
		  ifTrue: [ names second ]
		  ifFalse: [ names first ]
]

{ #category : 'naming' }
AvroClassMaker class >> accessorsFor: aFieldName [
	"Answer the names that a field can have in a class that I make, the first choice first."

	| variable |
	variable := aFieldName uncapitalized.
	(variable beginsWith: '_') ifTrue: [ variable := 'field' , variable ].
	^ {
		  variable.
		  (variable , 'Value') }
]

{ #category : 'naming' }
AvroClassMaker class >> isTaken: aString [
	"Say whether an accessor with this name would change what all objects do, or would be a word of the language. The messages value and size are common names of fields, and nothing breaks when an object answers them."

	(#( 'self' 'super' 'nil' 'true' 'false' 'thisContext' 'thisProcess' ) includes: aString) ifTrue: [ ^ true ].
	(#( 'value' 'size' ) includes: aString) ifTrue: [ ^ false ].
	^ (Object canUnderstand: aString asSymbol) or: [ Object canUnderstand: aString asSymbol asMutator ]
]

{ #category : 'making' }
AvroClassMaker >> compileAccessor: aName in: aClass [

	aClass
		compile: ('{1}{2}^ {1}' format: {
					 aName.
					 (String cr , String cr , String tab) })
		classified: 'accessing'.
	aClass
		compile: ('{1}: anObject{2}{1} := anObject' format: {
					 aName.
					 (String cr , String cr , String tab) })
		classified: 'accessing'
]

{ #category : 'making' }
AvroClassMaker >> makeClass: aName for: aRecordSchema [

	| accessors class |
	accessors := aRecordSchema fields collect: [ :each | self class accessorFor: each name ].
	accessors asSet size = accessors size ifFalse: [
			^ AvroMappingError signal:
				  ('two fields of {1} would have the same variable: write this class yourself' format: { aRecordSchema fullName }) ].
	class := (Object << aName asSymbol)
		         slots: (accessors collect: [ :each | each asSymbol ]);
		         package: packageName;
		         install.
	class comment: (aRecordSchema doc ifNil: [ 'I am the record {1} of an Avro schema.' format: { aRecordSchema fullName } ]).
	accessors do: [ :each | self compileAccessor: each in: class ].
	mapper mapClass: class toRecord: aRecordSchema.
	^ class
]

{ #category : 'making' }
AvroClassMaker >> makeClasses [
	"Check all names first, so that an error makes no class at all."

	| records names |
	records := mapper records select: [ :each | (mapper mappingOf: each) isNil ].
	names := records collect: [ :each | prefix , each name capitalized ].
	names withIndexDo: [ :name :index |
			((self class environment includesKey: name asSymbol) or: [ (names indexOf: name) < index ]) ifTrue: [
				^ AvroMappingError signal: ('there is a class {1} already: choose another prefix, or map the class yourself' format: { name }) ] ].
	^ records with: names collect: [ :record :name | self makeClass: name for: record ]
]

{ #category : 'initialization' }
AvroClassMaker >> setMapper: aMapper packageName: aPackageName prefix: aString [

	mapper := aMapper.
	packageName := aPackageName.
	prefix := aString
]
