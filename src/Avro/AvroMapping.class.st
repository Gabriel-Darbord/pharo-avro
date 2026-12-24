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
AvroMapping >> accessorsIn: aDictionary with: aBlock [
	"Answer the accessor of each field: what I was told, or the message with the selector that the block finds. Two fields with one message would lose a value."

	| owners |
	owners := Dictionary new.
	aDictionary keysAndValuesDo: [ :field :accessor | owners at: accessor put: field ].
	^ schema fields collect: [ :each |
			  aDictionary at: each name ifAbsent: [
					  | selector |
					  selector := aBlock value: each name.
					  (owners at: selector ifAbsentPut: [ each name ]) = each name
						  ifTrue: [ self messageOrVariable: selector ]
						  ifFalse: [ self failFor: each name because: ('has only the message {1} for two fields' format: { selector printString }) ] ] ]
]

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
	"Answer the selector that reads the field, or the name of its variable."

	^ (self namesFor: aFieldName)
		  detect: [ :each | (self understands: each) or: [ self hasVariable: each ] ]
		  ifNone: [ self failFor: aFieldName because: 'has no message and no variable to read it' ]
]

{ #category : 'private' }
AvroMapping >> hasVariable: aSymbol [

	^ mappedClass slotNamed: aSymbol ifFound: [ :slot | true ] ifNone: [ false ]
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
AvroMapping >> messageOrVariable: aSelector [
	"Answer the selector when the class has the message, and else a block that reads or writes the variable with this name."

	| slot |
	(self understands: aSelector) ifTrue: [ ^ aSelector ].
	slot := mappedClass slotNamed: (aSelector copyWithout: $:) asSymbol.
	^ aSelector isKeyword
		  ifTrue: [ [ :object :value | slot write: value to: object ] ]
		  ifFalse: [ [ :object | slot read: object ] ]
]

{ #category : 'private' }
AvroMapping >> namesFor: aFieldName [
	"The names that a field can have in a class: its own, those that a class made from the schema can have, and its own in camel case. The name of another field belongs to that one."

	| camelCase names |
	camelCase := String streamContents: [ :stream |
			             (aFieldName substrings: '_') withIndexDo: [ :part :index |
					             stream nextPutAll: (index = 1
							              ifTrue: [ part ]
							              ifFalse: [ part capitalized ]) ] ].
	names := { aFieldName } , (AvroClassMaker accessorsFor: aFieldName) , { camelCase }.
	^ names
		  reject: [ :each | each isEmpty or: [ each ~= aFieldName and: [ (schema fieldNamed: each) isNotNil ] ] ]
		  thenCollect: [ :each | each asSymbol ]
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

	^ orderedGetters ifNil: [ orderedGetters := self accessorsIn: getters with: [ :name | self getterFor: name ] ]
]

{ #category : 'private' }
AvroMapping >> orderedSetters [

	^ orderedSetters ifNil: [
		  orderedSetters := (self accessorsIn: setters with: [ :name | self setterFor: name ]) collect: [ :each | self asSetter: each ] ]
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
	"Answer the selector that writes the field. When there is only a variable, it is its name with a colon."

	^ ((self namesFor: aFieldName)
		   detect: [ :each | (self understands: each asMutator) or: [ self hasVariable: each ] ]
		   ifNone: [ self failFor: aFieldName because: 'has no message and no variable to write it' ]) asMutator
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
