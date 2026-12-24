"
I say how the objects of a class are read from the values of a record, and how they give these values back. An AvroMapper makes me with mapClass:to:.

- at:get:set: says how to read and write a field: each with a selector or a block. The block to read has the object, and the block to write has the object and the value.
- createWith: gives a block that makes the object from an AvroRecord. It is for classes whose objects do not change after they are made. No field is set then.

What I am not told, I derive from the names of the fields. A message is only taken when the class or one of its superclasses other than Object has it: the field ""class"" does not ask an object for its class.

```
| schema mapper |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""Place"",""fields"":[{""name"":""x"",""type"":""int""},{""name"":""y"",""type"":""int""}]}'.
mapper := AvroMapper on: schema.
(mapper mapClass: Point to: 'Place') createWith: [ :record | (record at: 'x') @ (record at: 'y') ].
mapper decode: (mapper encode: 3 @ 4)
```
"
Class {
	#name : 'AvroMapping',
	#superclass : 'Object',
	#instVars : [
		'mappedClass',
		'schema',
		'getters',
		'setters',
		'maker',
		'orderedGetters',
		'orderedSetters'
	],
	#category : 'Avro-Objects',
	#package : 'Avro',
	#tag : 'Objects'
}

{ #category : 'private' }
AvroMapping >> asSetter: aSelectorOrBlock [
	"A Symbol understands value:value: only from Pharo 14 on."

	^ aSelectorOrBlock isSymbol
		  ifTrue: [ [ :object :value | object perform: aSelectorOrBlock with: value ] ]
		  ifFalse: [ aSelectorOrBlock ]
]

{ #category : 'describing' }
AvroMapping >> at: aFieldName get: aSelectorOrBlock set: anotherSelectorOrBlock [
	"Say how the value of a field is read from an object, and how it is written to it."

	(schema fieldNamed: aFieldName) ifNil: [
			^ AvroMappingError signal: ('the record {1} has no field {2}' format: {
						   schema fullName.
						   aFieldName }) ].
	getters at: aFieldName put: aSelectorOrBlock.
	setters at: aFieldName put: anotherSelectorOrBlock.
	orderedGetters := orderedSetters := nil
]

{ #category : 'describing' }
AvroMapping >> createWith: aBlock [
	"Make the objects with a block that has an AvroRecord."

	maker := aBlock
]

{ #category : 'private' }
AvroMapping >> failFor: aFieldName because: aReason [

	^ AvroMappingError signal: ('the class {1} {2}: the field {3} of {4}. Say how with at:get:set:' format: {
				   mappedClass name.
				   aReason.
				   aFieldName.
				   schema fullName })
]

{ #category : 'private' }
AvroMapping >> getterFor: aFieldName [

	(self namesFor: aFieldName) do: [ :name |
			(self understands: name asSymbol) ifTrue: [ ^ name asSymbol ].
			mappedClass slotNamed: name asSymbol ifFound: [ :slot | ^ [ :object | slot read: object ] ] ifNone: [ ] ].
	^ self failFor: aFieldName because: 'has no message and no variable to read it'
]

{ #category : 'initialization' }
AvroMapping >> initialize [

	super initialize.
	getters := Dictionary new.
	setters := Dictionary new
]

{ #category : 'accessing' }
AvroMapping >> mappedClass [

	^ mappedClass
]

{ #category : 'private' }
AvroMapping >> namesFor: aFieldName [
	"The names that a field can have in a class: its own, the same in camel case, and those that a class made from the schema can have."

	| camelCase |
	camelCase := String streamContents: [ :stream |
			             (aFieldName substrings: '_') withIndexDo: [ :part :index |
					             stream nextPutAll: (index = 1
							              ifTrue: [ part ]
							              ifFalse: [ part capitalized ]) ] ].
	^ {
		  aFieldName.
		  camelCase } , (AvroClassMaker accessorsFor: aFieldName) reject: [ :each | each isEmpty ]
]

{ #category : 'converting' }
AvroMapping >> objectWith: anArray [
	"Answer an object with the values of the fields, which are in the order of the schema."

	| object |
	maker ifNotNil: [ ^ maker value: (AvroRecord schema: schema values: anArray) ].
	object := mappedClass new.
	self orderedSetters with: anArray do: [ :setter :value | setter value: object value: value ].
	^ object
]

{ #category : 'private' }
AvroMapping >> orderedGetters [

	^ orderedGetters ifNil: [
		  orderedGetters := schema fields collect: [ :each | getters at: each name ifAbsent: [ self getterFor: each name ] ] ]
]

{ #category : 'private' }
AvroMapping >> orderedSetters [

	^ orderedSetters ifNil: [
		  orderedSetters := schema fields collect: [ :each |
			                    self asSetter: (setters at: each name ifAbsent: [ self setterFor: each name ]) ] ]
]

{ #category : 'testing' }
AvroMapping >> rankOf: anObject [
	"Say how well an object fits: 0 when it is not of my class. An object of my class itself fits better than one of a subclass."

	^ anObject class == mappedClass
		  ifTrue: [ 4 ]
		  ifFalse: [
				  (anObject isKindOf: mappedClass)
					  ifTrue: [ 3 ]
					  ifFalse: [ 0 ] ]
]

{ #category : 'accessing' }
AvroMapping >> schema [

	^ schema
]

{ #category : 'initialization' }
AvroMapping >> setClass: aClass schema: aRecordSchema [

	mappedClass := aClass.
	schema := aRecordSchema
]

{ #category : 'private' }
AvroMapping >> setterFor: aFieldName [

	(self namesFor: aFieldName) do: [ :name |
			(self understands: name asSymbol asMutator) ifTrue: [ ^ name asSymbol asMutator ].
			mappedClass slotNamed: name asSymbol ifFound: [ :slot | ^ [ :object :value | slot write: value to: object ] ] ifNone: [ ] ].
	^ self failFor: aFieldName because: 'has no message and no variable to write it'
]

{ #category : 'private' }
AvroMapping >> understands: aSelector [
	"What all objects understand has nothing to do with a field."

	^ (mappedClass whichClassIncludesSelector: aSelector)
		  ifNil: [ false ]
		  ifNotNil: [ :class | class ~~ Object and: [ class ~~ ProtoObject ] ]
]

{ #category : 'converting' }
AvroMapping >> valuesOf: anObject [
	"Answer the values of the fields, in the order of the schema."

	^ self orderedGetters collect: [ :each | each value: anObject ]
]
