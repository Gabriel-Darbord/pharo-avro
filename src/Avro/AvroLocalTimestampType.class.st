"
I am a date and a time of the day without a time zone. When I write a DateAndTime, its offset is left out: noon in Paris and noon in Tokyo have the same bytes. When I read, I answer a DateAndTime with the offset 0.

```
| schema |
schema := AvroSchema fromString: '{""type"":""long"",""logicalType"":""local-timestamp-millis""}'.
schema decode: (schema encode: DateAndTime now)
```
"
Class {
	#name : 'AvroLocalTimestampType',
	#superclass : 'AvroTimestampType',
	#category : 'Avro-Logical types',
	#package : 'Avro',
	#tag : 'Logical types'
}

{ #category : 'accessing' }
AvroLocalTimestampType class >> prefix [

	^ 'local-timestamp-'
]

{ #category : 'private' }
AvroLocalTimestampType >> secondsOf: aDateAndTime [
	"The date and the time that the value shows, as if they were in UTC."

	^ (super secondsOf: aDateAndTime) + aDateAndTime offset asSeconds
]
