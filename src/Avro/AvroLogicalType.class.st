"
I turn the plain values of a type into more precise objects and back: the days of an int into a Date, for example. A schema has me when it names me in its attribute logicalType, and when I fit its type.

| logicalType | on | Pharo |
| --- | --- | --- |
| decimal | bytes, fixed | ScaledDecimal; an Integer or a Fraction can be written too |
| big-decimal | bytes | ScaledDecimal, as above |
| uuid | string, fixed of 16 | UUID |
| date | int | Date |
| time-millis, time-micros | int, long | Time |
| timestamp-millis, timestamp-micros, timestamp-nanos | long | DateAndTime in UTC |
| local-timestamp-millis, local-timestamp-micros, local-timestamp-nanos | long | DateAndTime with the offset 0, whose date and time are what counts |
| duration | fixed of 12 | AvroDuration |

The plain value can be written as well. A schema with a logical type that I do not know, or that does not fit its type, reads and writes plain values.

```
| schema |
schema := AvroSchema fromString: '{""type"":""int"",""logicalType"":""date""}'.
schema decode: (schema encode: (Date year: 2026 month: 1 day: 31))
```

To add a logical type, write a subclass with the class messages names and named:for:, and with valueFor:in:, plainValueFor:in: and accepts:.
"
Class {
	#name : 'AvroLogicalType',
	#superclass : 'Object',
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'instance creation' }
AvroLogicalType class >> for: aSchema [
	"Answer the logical type that the attributes of the schema name. Answer nil when they name none, one that I do not know, or one that does not fit the schema: its values are then plain."

	| typeName type |
	typeName := aSchema attributes at: 'logicalType' ifAbsent: [ ^ nil ].
	type := self allSubclasses detect: [ :each | each names includes: typeName ] ifNone: [ ^ nil ].
	^ type named: typeName for: aSchema
]

{ #category : 'instance creation' }
AvroLogicalType class >> named: aString for: aSchema [
	"Answer the logical type, or nil when it does not fit the type or the attributes of the schema."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
AvroLogicalType class >> names [
	"The names of the logical types that I read and write."

	^ #(  )
]

{ #category : 'testing' }
AvroLogicalType >> accepts: aValue [
	"Say whether the value is one that I make precise, and not a plain one."

	^ self subclassResponsibility
]

{ #category : 'resolving' }
AvroLogicalType >> conflictWith: aLogicalType [
	"Answer why I cannot read what was written with the other type, or nil."

	^ nil
]

{ #category : 'resolving' }
AvroLogicalType >> conflictWithDecimal [
	"Answer why a reader with a decimal cannot read what was written with me, or nil. A decimal that brings its scale is the only one that conflicts."

	^ nil
]

{ #category : 'testing' }
AvroLogicalType >> hasSameUnitAs: aLogicalType [
	"Say whether the other type writes each object as the same plain value."

	^ self class = aLogicalType class
]

{ #category : 'resolving' }
AvroLogicalType >> logicalTypeForDataOf: aLogicalType [
	"Answer the logical type that reads what was written with the other one, which may be nil. It is the other one when its values are of the same kind as mine, because the numbers have its unit."

	^ (aLogicalType isNotNil and: [ aLogicalType valueKind = self valueKind ])
		  ifTrue: [ aLogicalType ]
		  ifFalse: [ self ]
]

{ #category : 'converting' }
AvroLogicalType >> plainValueFor: aValue in: anEncoder [
	"Answer the value of the plain type. What I do not accept is answered as it is: it may be a plain value, and the type decides about that."

	^ self subclassResponsibility
]

{ #category : 'converting' }
AvroLogicalType >> valueFor: aPlainValue in: aDecoder [
	"Answer the precise object for a value of the plain type."

	^ self subclassResponsibility
]

{ #category : 'resolving' }
AvroLogicalType >> valueKind [
	"Two logical types with the same kind differ in their unit only: each can read what the other one wrote."

	^ self class
]
